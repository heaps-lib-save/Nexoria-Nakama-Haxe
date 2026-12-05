package nakama;

import nakama.data.*;
import nakama.transport.*;
import nakama.transport.HttpTransportInterface.InternalStatusCodes;
import nakama.realtime.*;
import haxe.Json;

/**
 * Default REST client implementation for Nakama server.
 */
class Client implements ClientInterface {
    var transport:HttpTransportInterface;
    var defaultErrorCallback:ErrorCallback;
    var userData:Dynamic;
    var host:String;
    var port:Int;
    var ssl:Bool;
    var serverKey:String;
    var rtClient:RtClient;

    public function new(parameters:ClientParameters, httpTransport:HttpTransportInterface) {
        host = parameters.host;
        port = parameters.port;
        ssl = parameters.ssl;
        serverKey = parameters.serverKey;
        transport = httpTransport;

        var scheme = ssl ? "https" : "http";
        var actualPort = port == DEFAULT_PORT ? 7350 : port;
        transport.setBaseUri('$scheme://$host:$actualPort');

        if (parameters.timeoutMs > 0) {
            transport.setTimeout(parameters.timeoutMs);
        }
    }

    public function setErrorCallback(errorCallback:ErrorCallback):Void {
        defaultErrorCallback = errorCallback;
    }

    public function setUserData(data:Dynamic):Void {
        userData = data;
    }

    public function getUserData():Dynamic {
        return userData;
    }

    public function disconnect():Void {
        transport.cancelAllRequests();
        if (rtClient != null) {
            rtClient.disconnect();
        }
    }

    public function tick():Void {
        transport.tick();
        if (rtClient != null) {
            rtClient.tick();
        }
    }

    public function createRtClient():RtClientPtr {
        var rt = new RtClient(host, port, ssl);
        rtClient = rt;
        return rt;
    }

    public function createRtClientWithTransport(transport:RtTransportPtr):RtClientPtr {
        var rt = new RtClient(host, port, ssl, transport);
        rtClient = rt;
        return rt;
    }

    // ===== Internal helpers =====

    function sendRequest(method:NHttpReqMethod, path:String, body:String, authToken:String,
                        onSuccess:String->Void, onError:ErrorCallback):Void {
        var headers:NStringMap = [
            "Accept" => "application/json",
            "Content-Type" => "application/json"
        ];

        if (authToken != null && authToken.length > 0) {
            if (authToken.indexOf(".") >= 0) {
                // JWT session token
                headers["Authorization"] = 'Bearer $authToken';
            } else {
                // Server key in "key:" format — use Basic auth (base64)
                var encoded = haxe.crypto.Base64.encode(haxe.io.Bytes.ofString(authToken));
                headers["Authorization"] = 'Basic $encoded';
            }
        }

        var req:NHttpRequest = {
            method: method,
            path: path,
            headers: headers,
            queryArgs: [],
            body: body != null ? body : ""
        };

        transport.request(req, response -> handleHttpResponse(response, onSuccess, onError));
    }

    function handleHttpResponse(response:NHttpResponse, onSuccess:String->Void, onError:ErrorCallback):Void {
        if (response.statusCode == 200 && (response.errorMessage == null || response.errorMessage == "")) {
            if (onSuccess != null) onSuccess(response.body);
        } else {
            handleHttpError(response, onError);
        }
    }

    function handleHttpError(response:NHttpResponse, onError:ErrorCallback):Void {
        var message = response.errorMessage;
        if (response.body != null && response.body != "") {
            try {
                var serverMessage:Dynamic = Reflect.field(Json.parse(response.body), "message");
                if (Std.isOfType(serverMessage, String) && serverMessage != "") message = serverMessage;
            } catch (_:haxe.Exception) {}
        }
        reportError({
            message: message != null && message != "" ? message : "HTTP error " + response.statusCode,
            code: mapHttpStatusToErrorCode(response.statusCode)
        }, onError);
    }

    function reportError(error:NError, onError:ErrorCallback):Void {
        if (onError != null) {
            onError(error);
        } else if (defaultErrorCallback != null) {
            defaultErrorCallback(error);
        }
    }

    function mapHttpStatusToErrorCode(statusCode:Int):ErrorCode {
        return switch (statusCode) {
            case 400: InvalidArgument;
            case 401: Unauthenticated;
            case 403: PermissionDenied;
            case 404: NotFound;
            case 409: AlreadyExists;
            case 0, 500, 502, 503, InternalStatusCodes.CONNECTION_ERROR: ConnectionError;
            case InternalStatusCodes.CANCELLED_BY_USER: CancelledByUser;
            case InternalStatusCodes.NOT_INITIALIZED_ERROR, InternalStatusCodes.INTERNAL_TRANSPORT_ERROR: InternalError;
            default: Unknown;
        }
    }

    function getAuthToken(session:SessionPtr):String {
        return session != null ? session.getAuthToken() : "";
    }

    function stringMapToDynamic(map:NStringMap):Dynamic {
        var obj:Dynamic = {};
        for (key in map.keys()) {
            Reflect.setField(obj, key, map[key]);
        }
        return obj;
    }

    function buildQueryString(args:Map<String, String>):String {
        var parts = [];
        for (key in args.keys()) {
            parts.push(StringTools.urlEncode(key) + "=" + StringTools.urlEncode(Std.string(args[key])));
        }
        return parts.length > 0 ? "?" + parts.join("&") : "";
    }

    // ===== Authentication =====
    public function authenticateDevice(id:String, username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var bodyObj:Dynamic = {
            id: id,
            username: u,
            create: create != null ? create : false,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/device?create=" + (create == true) + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateEmail(email:String, password:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            email: email,
            password: password,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/email?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateFacebook(accessToken:String, ?username:String, ?create:Bool, ?importFriends:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var imp = importFriends != null ? importFriends : false;
        var bodyObj:Dynamic = {
            token: accessToken,
            username: u,
            create: c,
            import_: imp,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/facebook?create=" + c + "&username=" + StringTools.urlEncode(u) + "&import=" + imp, body, successCallback, errorCallback);
    }

    public function authenticateGoogle(accessToken:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            token: accessToken,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/google?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateGameCenter(playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            player_id: playerId,
            bundle_id: bundleId,
            timestamp_seconds: timestampSeconds,
            salt: salt,
            signature: signature,
            public_key_url: publicKeyUrl,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/gamecenter?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateApple(token:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            token: token,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/apple?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateCustom(id:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            id: id,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/custom?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateSteam(token:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var u = username != null ? username : "";
        var c = create != null ? create : false;
        var bodyObj:Dynamic = {
            token: token,
            username: u,
            create: c,
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/authenticate/steam?create=" + c + "&username=" + StringTools.urlEncode(u), body, successCallback, errorCallback);
    }

    public function authenticateRefresh(session:SessionPtr, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {
            token: session.getRefreshToken(),
        };
        if (vars != null) bodyObj.vars = stringMapToDynamic(vars);
        var body = Json.stringify(bodyObj);
        sendSessionRequest("/v2/account/session/refresh", body, successCallback, errorCallback);
    }

    public function sessionLogout(session:SessionPtr, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var body = Json.stringify({
            token: session.getAuthToken(),
            refresh_token: session.getRefreshToken()
        });
        sendRequest(POST, "/v2/session/logout", body, getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    // ===== Authentication (async variants) =====
    public function authenticateDeviceAsync(id:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateDevice(id, username != null ? username : "", create, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateEmailAsync(email:String, password:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateEmail(email, password, username != null ? username : "", create, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateFacebookAsync(accessToken:String, ?username:String, ?create:Bool, ?importFriends:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateFacebook(accessToken, username != null ? username : "", create != null ? create : false, importFriends != null ? importFriends : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateGoogleAsync(accessToken:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateGoogle(accessToken, username != null ? username : "", create != null ? create : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateGameCenterAsync(playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateGameCenter(playerId, bundleId, timestampSeconds, salt, signature, publicKeyUrl, username != null ? username : "", create != null ? create : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateAppleAsync(token:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateApple(token, username != null ? username : "", create != null ? create : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateCustomAsync(id:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateCustom(id, username != null ? username : "", create != null ? create : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateSteamAsync(token:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateSteam(token, username != null ? username : "", create != null ? create : false, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function authenticateRefreshAsync(session:SessionPtr, ?vars:NStringMap):Promise<SessionPtr> {
        var p = new Promise<SessionPtr>();
        authenticateRefresh(session, vars, function(session) p.resolve(session), function(e) p.reject(e));
        return p;
    }
    public function sessionLogoutAsync(session:SessionPtr):Promise<Unit> {
        var p = new Promise<Unit>();
        sessionLogout(session, function() p.resolve(null), function(e) p.reject(e));
        return p;
    }

    // ===== Linking =====
    function sendLinkRequest(session:SessionPtr, path:String, body:Dynamic, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, path, Json.stringify(body), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function linkFacebook(session:SessionPtr, accessToken:String, ?importFriends:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/facebook", {token: accessToken, import_: importFriends != null ? importFriends : false}, successCallback, errorCallback);
    }
    public function linkEmail(session:SessionPtr, email:String, password:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/email", {email: email, password: password}, successCallback, errorCallback);
    }
    public function linkDevice(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/device", {id: id}, successCallback, errorCallback);
    }
    public function linkGoogle(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/google", {token: accessToken}, successCallback, errorCallback);
    }
    public function linkGameCenter(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/gamecenter", {player_id: playerId, bundle_id: bundleId, timestamp_seconds: timestampSeconds, salt: salt, signature: signature, public_key_url: publicKeyUrl}, successCallback, errorCallback);
    }
    public function linkApple(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/apple", {token: token}, successCallback, errorCallback);
    }
    public function linkSteam(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/steam", {token: token}, successCallback, errorCallback);
    }
    public function linkCustom(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/link/custom", {id: id}, successCallback, errorCallback);
    }
    public function unlinkFacebook(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/facebook", {token: accessToken}, successCallback, errorCallback);
    }
    public function unlinkEmail(session:SessionPtr, email:String, password:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/email", {email: email, password: password}, successCallback, errorCallback);
    }
    public function unlinkDevice(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/device", {id: id}, successCallback, errorCallback);
    }
    public function unlinkGoogle(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/google", {token: accessToken}, successCallback, errorCallback);
    }
    public function unlinkGameCenter(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/gamecenter", {player_id: playerId, bundle_id: bundleId, timestamp_seconds: timestampSeconds, salt: salt, signature: signature, public_key_url: publicKeyUrl}, successCallback, errorCallback);
    }
    public function unlinkApple(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/apple", {token: token}, successCallback, errorCallback);
    }
    public function unlinkSteam(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/steam", {token: token}, successCallback, errorCallback);
    }
    public function unlinkCustom(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/account/unlink/custom", {id: id}, successCallback, errorCallback);
    }
    public function importFacebookFriends(session:SessionPtr, token:String, ?reset:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendLinkRequest(session, "/v2/friend/facebook", {token: token, reset: reset != null ? reset : false}, successCallback, errorCallback);
    }

    // ===== Linking (async variants) =====
    public function linkFacebookAsync(session:SessionPtr, accessToken:String, ?importFriends:Bool):Promise<Unit> { var p = new Promise<Unit>(); linkFacebook(session, accessToken, importFriends, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkEmailAsync(session:SessionPtr, email:String, password:String):Promise<Unit> { var p = new Promise<Unit>(); linkEmail(session, email, password, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkDeviceAsync(session:SessionPtr, id:String):Promise<Unit> { var p = new Promise<Unit>(); linkDevice(session, id, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkGoogleAsync(session:SessionPtr, accessToken:String):Promise<Unit> { var p = new Promise<Unit>(); linkGoogle(session, accessToken, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkGameCenterAsync(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String):Promise<Unit> { var p = new Promise<Unit>(); linkGameCenter(session, playerId, bundleId, timestampSeconds, salt, signature, publicKeyUrl, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkAppleAsync(session:SessionPtr, token:String):Promise<Unit> { var p = new Promise<Unit>(); linkApple(session, token, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkSteamAsync(session:SessionPtr, token:String):Promise<Unit> { var p = new Promise<Unit>(); linkSteam(session, token, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function linkCustomAsync(session:SessionPtr, id:String):Promise<Unit> { var p = new Promise<Unit>(); linkCustom(session, id, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkFacebookAsync(session:SessionPtr, accessToken:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkFacebook(session, accessToken, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkEmailAsync(session:SessionPtr, email:String, password:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkEmail(session, email, password, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkDeviceAsync(session:SessionPtr, id:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkDevice(session, id, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkGoogleAsync(session:SessionPtr, accessToken:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkGoogle(session, accessToken, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkGameCenterAsync(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkGameCenter(session, playerId, bundleId, timestampSeconds, salt, signature, publicKeyUrl, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkAppleAsync(session:SessionPtr, token:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkApple(session, token, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkSteamAsync(session:SessionPtr, token:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkSteam(session, token, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function unlinkCustomAsync(session:SessionPtr, id:String):Promise<Unit> { var p = new Promise<Unit>(); unlinkCustom(session, id, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function importFacebookFriendsAsync(session:SessionPtr, token:String, ?reset:Bool):Promise<Unit> { var p = new Promise<Unit>(); importFacebookFriends(session, token, reset, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Account =====
    public function getAccount(session:SessionPtr, ?successCallback:NAccount->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(GET, "/v2/account", "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function deleteAccount(session:SessionPtr, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(DEL, "/v2/account", "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function updateAccount(session:SessionPtr, ?username:String, ?displayName:String, ?avatarUrl:String, ?langTag:String, ?location:String, ?timezone:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {};
        if (username != null) bodyObj.username = username;
        if (displayName != null) bodyObj.display_name = displayName;
        if (avatarUrl != null) bodyObj.avatar_url = avatarUrl;
        if (langTag != null) bodyObj.lang_tag = langTag;
        if (location != null) bodyObj.location = location;
        if (timezone != null) bodyObj.timezone = timezone;
        sendRequest(PUT, "/v2/account", Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function getAccountAsync(session:SessionPtr):Promise<NAccount> { var p = new Promise<NAccount>(); getAccount(session, function(a) p.resolve(a), function(e) p.reject(e)); return p; }
    public function deleteAccountAsync(session:SessionPtr):Promise<Unit> { var p = new Promise<Unit>(); deleteAccount(session, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function updateAccountAsync(session:SessionPtr, ?username:String, ?displayName:String, ?avatarUrl:String, ?langTag:String, ?location:String, ?timezone:String):Promise<Unit> { var p = new Promise<Unit>(); updateAccount(session, username, displayName, avatarUrl, langTag, location, timezone, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Users =====
    public function getUsers(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?facebookIds:Array<String>, ?successCallback:NUsers->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/user?ids=" + [for (id in ids) StringTools.urlEncode(id)].join("&ids=");
        if (usernames != null && usernames.length > 0) path += "&usernames=" + [for (u in usernames) StringTools.urlEncode(u)].join("&usernames=");
        if (facebookIds != null && facebookIds.length > 0) path += "&facebook_ids=" + [for (fid in facebookIds) StringTools.urlEncode(fid)].join("&facebook_ids=");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function getUsersAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?facebookIds:Array<String>):Promise<NUsers> { var p = new Promise<NUsers>(); getUsers(session, ids, usernames, facebookIds, function(u) p.resolve(u), function(e) p.reject(e)); return p; }

    // ===== Friends =====
    public function addFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {ids: ids};
        if (usernames != null && usernames.length > 0) bodyObj.usernames = usernames;
        sendRequest(POST, "/v2/friend", Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function deleteFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {ids: ids};
        if (usernames != null && usernames.length > 0) bodyObj.usernames = usernames;
        sendRequest(DEL, "/v2/friend", Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function blockFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {ids: ids};
        if (usernames != null && usernames.length > 0) bodyObj.usernames = usernames;
        sendRequest(POST, "/v2/friend/block", Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listFriends(session:SessionPtr, ?limit:Int, ?state:NFriendState, ?cursor:String, ?successCallback:NFriendList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/friend";
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (state != null) args.push("state=" + state.getIndex());
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function addFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); addFriends(session, ids, usernames, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function deleteFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); deleteFriends(session, ids, usernames, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function blockFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); blockFriends(session, ids, usernames, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function listFriendsAsync(session:SessionPtr, ?limit:Int, ?state:NFriendState, ?cursor:String):Promise<NFriendList> { var p = new Promise<NFriendList>(); listFriends(session, limit, state, cursor, function(f) p.resolve(f), function(e) p.reject(e)); return p; }

    // ===== Groups =====
    public function createGroup(session:SessionPtr, name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?maxCount:Int, ?successCallback:NGroup->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {name: name};
        if (description != null) bodyObj.description = description;
        if (avatarUrl != null) bodyObj.avatar_url = avatarUrl;
        if (langTag != null) bodyObj.lang_tag = langTag;
        if (open != null) bodyObj.open = open;
        if (maxCount != null) bodyObj.max_count = maxCount;
        sendRequest(POST, "/v2/group", Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function deleteGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(DEL, "/v2/group/" + groupId, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function addGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/add", Json.stringify({user_ids: ids}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listGroupUsers(session:SessionPtr, groupId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NGroupUserList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/group/" + groupId + "/user";
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (state != null) args.push("state=" + state.getIndex());
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function kickGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/kick", Json.stringify({user_ids: ids}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function joinGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/join", "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function leaveGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/leave", "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listGroups(session:SessionPtr, name:String, ?limit:Int, ?cursor:String, ?successCallback:NGroupList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/group";
        var args = [];
        if (name != null && name.length > 0) args.push("name=" + StringTools.urlEncode(name));
        if (limit != null && limit > 0) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listUserGroups(session:SessionPtr, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NUserGroupList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/user/groups";
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (state != null) args.push("state=" + state.getIndex());
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listUserGroupsForUser(session:SessionPtr, userId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NUserGroupList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/user/" + userId + "/groups";
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (state != null) args.push("state=" + state.getIndex());
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function promoteGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/promote", Json.stringify({user_ids: ids}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function demoteGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/group/" + groupId + "/demote", Json.stringify({user_ids: ids}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function updateGroup(session:SessionPtr, groupId:String, ?name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {};
        if (name != null) bodyObj.name = name;
        if (description != null) bodyObj.description = description;
        if (avatarUrl != null) bodyObj.avatar_url = avatarUrl;
        if (langTag != null) bodyObj.lang_tag = langTag;
        if (open != null) bodyObj.open = open;
        sendRequest(PUT, "/v2/group/" + groupId, Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    // ===== Groups (async) =====
    public function createGroupAsync(session:SessionPtr, name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?maxCount:Int):Promise<NGroup> { var p = new Promise<NGroup>(); createGroup(session, name, description, avatarUrl, langTag, open, maxCount, function(g) p.resolve(g), function(e) p.reject(e)); return p; }
    public function deleteGroupAsync(session:SessionPtr, groupId:String):Promise<Unit> { var p = new Promise<Unit>(); deleteGroup(session, groupId, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function addGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); addGroupUsers(session, groupId, ids, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function listGroupUsersAsync(session:SessionPtr, groupId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NGroupUserList> { var p = new Promise<NGroupUserList>(); listGroupUsers(session, groupId, limit, state, cursor, function(g) p.resolve(g), function(e) p.reject(e)); return p; }
    public function kickGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); kickGroupUsers(session, groupId, ids, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function joinGroupAsync(session:SessionPtr, groupId:String):Promise<Unit> { var p = new Promise<Unit>(); joinGroup(session, groupId, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function leaveGroupAsync(session:SessionPtr, groupId:String):Promise<Unit> { var p = new Promise<Unit>(); leaveGroup(session, groupId, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function listGroupsAsync(session:SessionPtr, name:String, ?limit:Int, ?cursor:String):Promise<NGroupList> { var p = new Promise<NGroupList>(); listGroups(session, name, limit, cursor, function(g) p.resolve(g), function(e) p.reject(e)); return p; }
    public function listUserGroupsAsync(session:SessionPtr, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NUserGroupList> { var p = new Promise<NUserGroupList>(); listUserGroups(session, limit, state, cursor, function(g) p.resolve(g), function(e) p.reject(e)); return p; }
    public function listUserGroupsForUserAsync(session:SessionPtr, userId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NUserGroupList> { var p = new Promise<NUserGroupList>(); listUserGroupsForUser(session, userId, limit, state, cursor, function(g) p.resolve(g), function(e) p.reject(e)); return p; }
    public function promoteGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); promoteGroupUsers(session, groupId, ids, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function demoteGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); demoteGroupUsers(session, groupId, ids, function() p.resolve(null), function(e) p.reject(e)); return p; }
    public function updateGroupAsync(session:SessionPtr, groupId:String, ?name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool):Promise<Unit> { var p = new Promise<Unit>(); updateGroup(session, groupId, name, description, avatarUrl, langTag, open, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Leaderboards =====
    public function listLeaderboardRecords(session:SessionPtr, leaderboardId:String, ?ownerIds:Array<String>, ?limit:Int, ?cursor:String, ?successCallback:NLeaderboardRecordList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/leaderboard/" + leaderboardId;
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        var body = ownerIds != null && ownerIds.length > 0 ? Json.stringify({owner_ids: ownerIds}) : "";
        sendRequest(GET, path, body, getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listLeaderboardRecordsAroundOwner(session:SessionPtr, leaderboardId:String, ownerId:String, ?limit:Int, ?successCallback:NLeaderboardRecordList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/leaderboard/" + leaderboardId + "/owner/" + ownerId;
        if (limit != null) path += "?limit=" + limit;
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function writeLeaderboardRecord(session:SessionPtr, leaderboardId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String, ?successCallback:NLeaderboardRecord->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {score: Std.string(score)};
        if (subscore != null) bodyObj.subscore = Std.string(subscore);
        if (metadata != null) bodyObj.metadata = metadata;
        sendRequest(POST, "/v2/leaderboard/" + leaderboardId, Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function deleteLeaderboardRecord(session:SessionPtr, leaderboardId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(DEL, "/v2/leaderboard/" + leaderboardId, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listLeaderboardRecordsAsync(session:SessionPtr, leaderboardId:String, ?ownerIds:Array<String>, ?limit:Int, ?cursor:String):Promise<NLeaderboardRecordList> { var p = new Promise<NLeaderboardRecordList>(); listLeaderboardRecords(session, leaderboardId, ownerIds, limit, cursor, function(r) p.resolve(r), function(e) p.reject(e)); return p; }
    public function listLeaderboardRecordsAroundOwnerAsync(session:SessionPtr, leaderboardId:String, ownerId:String, ?limit:Int):Promise<NLeaderboardRecordList> { var p = new Promise<NLeaderboardRecordList>(); listLeaderboardRecordsAroundOwner(session, leaderboardId, ownerId, limit, function(r) p.resolve(r), function(e) p.reject(e)); return p; }
    public function writeLeaderboardRecordAsync(session:SessionPtr, leaderboardId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String):Promise<NLeaderboardRecord> { var p = new Promise<NLeaderboardRecord>(); writeLeaderboardRecord(session, leaderboardId, score, subscore, metadata, function(r) p.resolve(r), function(e) p.reject(e)); return p; }
    public function deleteLeaderboardRecordAsync(session:SessionPtr, leaderboardId:String):Promise<Unit> { var p = new Promise<Unit>(); deleteLeaderboardRecord(session, leaderboardId, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Tournaments =====
    public function listTournaments(session:SessionPtr, ?categoryStart:Int, ?categoryEnd:Int, ?startTime:Int, ?endTime:Int, ?limit:Int, ?cursor:String, ?successCallback:NTournamentList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/tournament";
        var args = [];
        if (categoryStart != null) args.push("category_start=" + categoryStart);
        if (categoryEnd != null) args.push("category_end=" + categoryEnd);
        if (startTime != null) args.push("start_time=" + startTime);
        if (endTime != null) args.push("end_time=" + endTime);
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listTournamentRecords(session:SessionPtr, tournamentId:String, ?limit:Int, ?cursor:String, ?ownerIds:Array<String>, ?successCallback:NTournamentRecordList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/tournament/" + tournamentId;
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        var body = ownerIds != null && ownerIds.length > 0 ? Json.stringify({owner_ids: ownerIds}) : "";
        sendRequest(GET, path, body, getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listTournamentRecordsAroundOwner(session:SessionPtr, tournamentId:String, ownerId:String, ?limit:Int, ?successCallback:NTournamentRecordList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/tournament/" + tournamentId + "/owner/" + ownerId;
        if (limit != null) path += "?limit=" + limit;
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function writeTournamentRecord(session:SessionPtr, tournamentId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String, ?successCallback:NLeaderboardRecord->Void, ?errorCallback:ErrorCallback):Void {
        var bodyObj:Dynamic = {score: Std.string(score)};
        if (subscore != null) bodyObj.subscore = Std.string(subscore);
        if (metadata != null) bodyObj.metadata = metadata;
        sendRequest(POST, "/v2/tournament/" + tournamentId, Json.stringify(bodyObj), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function joinTournament(session:SessionPtr, tournamentId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/tournament/" + tournamentId + "/join", "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listTournamentsAsync(session:SessionPtr, ?categoryStart:Int, ?categoryEnd:Int, ?startTime:Int, ?endTime:Int, ?limit:Int, ?cursor:String):Promise<NTournamentList> { var p = new Promise<NTournamentList>(); listTournaments(session, categoryStart, categoryEnd, startTime, endTime, limit, cursor, function(t) p.resolve(t), function(e) p.reject(e)); return p; }
    public function listTournamentRecordsAsync(session:SessionPtr, tournamentId:String, ?limit:Int, ?cursor:String, ?ownerIds:Array<String>):Promise<NTournamentRecordList> { var p = new Promise<NTournamentRecordList>(); listTournamentRecords(session, tournamentId, limit, cursor, ownerIds, function(t) p.resolve(t), function(e) p.reject(e)); return p; }
    public function listTournamentRecordsAroundOwnerAsync(session:SessionPtr, tournamentId:String, ownerId:String, ?limit:Int):Promise<NTournamentRecordList> { var p = new Promise<NTournamentRecordList>(); listTournamentRecordsAroundOwner(session, tournamentId, ownerId, limit, function(t) p.resolve(t), function(e) p.reject(e)); return p; }
    public function writeTournamentRecordAsync(session:SessionPtr, tournamentId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String):Promise<NLeaderboardRecord> { var p = new Promise<NLeaderboardRecord>(); writeTournamentRecord(session, tournamentId, score, subscore, metadata, function(r) p.resolve(r), function(e) p.reject(e)); return p; }
    public function joinTournamentAsync(session:SessionPtr, tournamentId:String):Promise<Unit> { var p = new Promise<Unit>(); joinTournament(session, tournamentId, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Matches =====
    public function listMatches(session:SessionPtr, ?minSize:Int, ?maxSize:Int, ?limit:Int, ?label:String, ?query:String, ?authoritative:Bool, ?successCallback:NMatchList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/match";
        var args = [];
        if (minSize != null) args.push("min_size=" + minSize);
        if (maxSize != null) args.push("max_size=" + maxSize);
        if (limit != null) args.push("limit=" + limit);
        if (label != null && label.length > 0) args.push("label=" + StringTools.urlEncode(label));
        if (query != null && query.length > 0) args.push("query=" + StringTools.urlEncode(query));
        if (authoritative != null) args.push("authoritative=" + authoritative);
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listMatchesAsync(session:SessionPtr, ?minSize:Int, ?maxSize:Int, ?limit:Int, ?label:String, ?query:String, ?authoritative:Bool):Promise<NMatchList> { var p = new Promise<NMatchList>(); listMatches(session, minSize, maxSize, limit, label, query, authoritative, function(m) p.resolve(m), function(e) p.reject(e)); return p; }

    // ===== Notifications =====
    public function listNotifications(session:SessionPtr, ?limit:Int, ?cacheableCursor:String, ?successCallback:NNotificationList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/notification";
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cacheableCursor != null && cacheableCursor.length > 0) args.push("cacheable_cursor=" + StringTools.urlEncode(cacheableCursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function deleteNotifications(session:SessionPtr, notificationIds:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(DEL, "/v2/notification", Json.stringify({ids: notificationIds}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listNotificationsAsync(session:SessionPtr, ?limit:Int, ?cacheableCursor:String):Promise<NNotificationList> { var p = new Promise<NNotificationList>(); listNotifications(session, limit, cacheableCursor, function(n) p.resolve(n), function(e) p.reject(e)); return p; }
    public function deleteNotificationsAsync(session:SessionPtr, notificationIds:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); deleteNotifications(session, notificationIds, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== Channel Messages =====
    public function listChannelMessages(session:SessionPtr, channelId:String, ?limit:Int, ?cursor:String, ?forward:Bool, ?successCallback:NChannelMessageList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/channel/" + channelId;
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (forward != null) args.push("forward=" + forward);
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listChannelMessagesAsync(session:SessionPtr, channelId:String, ?limit:Int, ?cursor:String, ?forward:Bool):Promise<NChannelMessageList> { var p = new Promise<NChannelMessageList>(); listChannelMessages(session, channelId, limit, cursor, forward, function(m) p.resolve(m), function(e) p.reject(e)); return p; }

    // ===== Storage =====
    public function listStorageObjects(session:SessionPtr, collection:String, ?limit:Int, ?cursor:String, ?successCallback:NStorageObjectList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/storage/" + collection;
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function listUsersStorageObjects(session:SessionPtr, collection:String, userId:String, ?limit:Int, ?cursor:String, ?successCallback:NStorageObjectList->Void, ?errorCallback:ErrorCallback):Void {
        var path = "/v2/storage/" + collection + "/" + userId;
        var args = [];
        if (limit != null) args.push("limit=" + limit);
        if (cursor != null && cursor.length > 0) args.push("cursor=" + StringTools.urlEncode(cursor));
        if (args.length > 0) path += "?" + args.join("&");
        sendRequest(GET, path, "", getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function writeStorageObjects(session:SessionPtr, objects:Array<NStorageObjectWrite>, ?successCallback:NStorageObjectAcks->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(PUT, "/v2/storage", Json.stringify({objects: objects}), getAuthToken(session), function(json:String) {
            if (successCallback != null) {
                var data = Json.parse(json);
                successCallback(Reflect.field(data, "acks"));
            }
        }, errorCallback);
    }

    public function readStorageObjects(session:SessionPtr, objectIds:Array<NReadStorageObjectId>, ?successCallback:NStorageObjects->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(POST, "/v2/storage", Json.stringify({object_ids: objectIds}), getAuthToken(session), function(json:String) {
            if (successCallback != null) {
                var data = Json.parse(json);
                successCallback(Reflect.field(data, "objects"));
            }
        }, errorCallback);
    }

    public function deleteStorageObjects(session:SessionPtr, objectIds:Array<NDeleteStorageObjectId>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void {
        sendRequest(PUT, "/v2/storage/delete", Json.stringify({object_ids: objectIds}), getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listStorageObjectsAsync(session:SessionPtr, collection:String, ?limit:Int, ?cursor:String):Promise<NStorageObjectList> { var p = new Promise<NStorageObjectList>(); listStorageObjects(session, collection, limit, cursor, function(o) p.resolve(o), function(e) p.reject(e)); return p; }
    public function listUsersStorageObjectsAsync(session:SessionPtr, collection:String, userId:String, ?limit:Int, ?cursor:String):Promise<NStorageObjectList> { var p = new Promise<NStorageObjectList>(); listUsersStorageObjects(session, collection, userId, limit, cursor, function(o) p.resolve(o), function(e) p.reject(e)); return p; }
    public function writeStorageObjectsAsync(session:SessionPtr, objects:Array<NStorageObjectWrite>):Promise<NStorageObjectAcks> { var p = new Promise<NStorageObjectAcks>(); writeStorageObjects(session, objects, function(a) p.resolve(a), function(e) p.reject(e)); return p; }
    public function readStorageObjectsAsync(session:SessionPtr, objectIds:Array<NReadStorageObjectId>):Promise<NStorageObjects> { var p = new Promise<NStorageObjects>(); readStorageObjects(session, objectIds, function(o) p.resolve(o), function(e) p.reject(e)); return p; }
    public function deleteStorageObjectsAsync(session:SessionPtr, objectIds:Array<NDeleteStorageObjectId>):Promise<Unit> { var p = new Promise<Unit>(); deleteStorageObjects(session, objectIds, function() p.resolve(null), function(e) p.reject(e)); return p; }

    // ===== RPC =====
    public function rpc(session:SessionPtr, id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:ErrorCallback):Void {
        var body = payload != null ? payload : "";
        sendRequest(POST, "/v2/rpc/" + id, body, getAuthToken(session), function(json:String) {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback);
    }

    public function rpcWithHttpKey(httpKey:String, id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:ErrorCallback):Void {
        var body = payload != null ? payload : "";
        var headers:NStringMap = [
            "Accept" => "application/json",
            "Content-Type" => "application/json"
        ];
        var req:NHttpRequest = {
            method: POST,
            path: "/v2/rpc/" + id + "?http_key=" + httpKey,
            headers: headers,
            queryArgs: [],
            body: body
        };
        transport.request(req, response -> handleHttpResponse(response, json -> {
            if (successCallback != null) successCallback(Json.parse(json));
        }, errorCallback));
    }

    public function rpcAsync(session:SessionPtr, id:String, ?payload:String):Promise<NRpc> { var p = new Promise<NRpc>(); rpc(session, id, payload, function(r) p.resolve(r), function(e) p.reject(e)); return p; }
    public function rpcWithHttpKeyAsync(httpKey:String, id:String, ?payload:String):Promise<NRpc> { var p = new Promise<NRpc>(); rpcWithHttpKey(httpKey, id, payload, function(r) p.resolve(r), function(e) p.reject(e)); return p; }

    // ===== Session helper =====
    function sendSessionRequest(path:String, body:String, onSuccess:SessionPtr->Void, onError:ErrorCallback):Void {
        sendRequest(POST, path, body, serverKey + ":", json -> {
            var session:SessionPtr;
            try {
                session = parseSession(json);
            } catch (_:haxe.Exception) {
                reportError({code: InternalError, message: "Invalid authentication response"}, onError);
                return;
            }
            if (onSuccess != null) onSuccess(session);
        }, onError);
    }

    function parseSession(json:String):SessionPtr {
        var data:Dynamic = Json.parse(json);
        var token:Dynamic = Reflect.field(data, "token");
        if (!Std.isOfType(token, String) || token == "") throw new haxe.Exception("Missing authentication token");
        var refreshToken:String = Reflect.field(data, "refresh_token") != null ? Reflect.field(data, "refresh_token") : "";
        var session = new Session(token, refreshToken);
        if (session.getExpireTime() == 0) throw new haxe.Exception("Invalid authentication token");
        if (Reflect.field(data, "created") != null) session.created = Reflect.field(data, "created");
        return session;
    }
}
