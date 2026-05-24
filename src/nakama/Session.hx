package nakama;

import haxe.crypto.Base64;
import haxe.io.Bytes;

/**
 * Default implementation of SessionInterface.
 * Parses a JWT auth token to extract session information.
 */
class Session implements SessionInterface {
    public var authToken(default, null):String;
    public var refreshToken(default, null):String;
    public var created(default, default):Bool;
    public var username(default, null):String;
    public var userId(default, null):String;
    public var createTime(default, null):NTimestamp;
    public var expireTime(default, null):NTimestamp;
    public var variables(default, null):NStringMap;

    static var BASE64URL_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

    public function new(authToken:String, refreshToken:String) {
        this.authToken = authToken;
        this.refreshToken = refreshToken;
        this.variables = new Map<String, String>();
        parseToken(authToken);
    }

    function parseToken(token:String) {
        try {
            var parts = token.split(".");
            if (parts.length < 2) return;

            // Decode JWT payload (base64url with custom alphabet)
            var payload = base64urlDecode(parts[1]);
            var json:haxe.DynamicAccess<Dynamic> = haxe.Json.parse(payload);

            created = json.exists("iat");
            expireTime = json.exists("exp") ? cast(json["exp"], Int) * 1000 : 0;
            username = json.exists("usn") ? cast(json["usn"], String) : "";
            userId = json.exists("uid") ? cast(json["uid"], String) : "";

            if (json.exists("vrs")) {
                var vrs:haxe.DynamicAccess<Dynamic> = json["vrs"];
                for (key in vrs.keys()) {
                    variables.set(key, Std.string(vrs[key]));
                }
            }
        } catch (e:Dynamic) {
            // Token parsing failed - leave defaults
        }
    }

    static function base64urlDecode(input:String):String {
        // Convert base64url to standard base64
        var b64 = StringTools.replace(input, "-", "+");
        b64 = StringTools.replace(b64, "_", "/");
        // Add padding
        while (b64.length % 4 != 0) b64 += "=";
        var bytes = Base64.decode(b64);
        return bytes.toString();
    }

    public function getAuthToken():String return authToken;
    public function getRefreshToken():String return refreshToken;
    public function isCreated():Bool return created;
    public function getUsername():String return username;
    public function getUserId():String return userId;
    public function getCreateTime():NTimestamp return createTime;
    public function getExpireTime():NTimestamp return expireTime;

    public function isExpired():Bool {
        return isExpiredAt(Utils.getUnixTimestampMs());
    }

    public function isExpiredAt(now:NTimestamp):Bool {
        return expireTime <= now;
    }

    public function isRefreshExpired():Bool {
        return isRefreshExpiredAt(Utils.getUnixTimestampMs());
    }

    public function isRefreshExpiredAt(now:NTimestamp):Bool {
        return expireTime <= now;
    }

    public function getVariables():NStringMap return variables;
    public function getVariable(name:String):String return variables[name];

    /**
     * Restore a session from an authentication token.
     * @param token The authentication token from a session.
     * @param refreshToken The refresh token from a session.
     * @return A session restored from the authentication token.
     */
    public static function restoreSession(token:String, refreshToken:String):SessionPtr {
        return new Session(token, refreshToken);
    }
}
