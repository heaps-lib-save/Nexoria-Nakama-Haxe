package nakama;

import haxe.Int64;
import haxe.crypto.Base64;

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

    var refreshExpireTime:NTimestamp;

    public function new(authToken:String, refreshToken:String) {
        this.authToken = authToken;
        this.refreshToken = refreshToken;
        var claims = decodeClaims(authToken);
        created = claims.exists("iat");
        createTime = timestampMs(claims["iat"]);
        expireTime = timestampMs(claims["exp"]);
        refreshExpireTime = timestampMs(decodeClaims(refreshToken)["exp"]);
        username = stringClaim(claims["usn"]);
        userId = stringClaim(claims["uid"]);
        variables = new Map<String, String>();
        var claimsVariables = claims["vrs"];
        if (isObject(claimsVariables)) {
            for (key in Reflect.fields(claimsVariables)) {
                variables.set(key, Std.string(Reflect.field(claimsVariables, key)));
            }
        }
    }

    static function decodeClaims(token:String):haxe.DynamicAccess<Dynamic> {
        if (token == null) return {};
        var parts = token.split(".");
        if (parts.length != 3 || parts[0] == "" || parts[1] == "" || parts[2] == "") return {};
        try {
            var claims = haxe.Json.parse(base64urlDecode(parts[1]));
            return isObject(claims) ? claims : {};
        } catch (_:haxe.Exception) {
            return {};
        }
    }

    static function isObject(value:Dynamic):Bool {
        return value != null && Reflect.isObject(value) && !Std.isOfType(value, Array) && !Std.isOfType(value, String);
    }

    static function stringClaim(value:Dynamic):String {
        return Std.isOfType(value, String) ? value : "";
    }

    static function timestampMs(value:Dynamic):NTimestamp {
        if (!Std.isOfType(value, Int) && !Std.isOfType(value, Float)) return 0;
        var seconds:Float = value;
        // JSON numbers can represent integers exactly through 2^53-1. That bound
        // still fits in a signed Int64 after conversion from seconds to milliseconds.
        if (!Math.isFinite(seconds) || seconds <= 0 || seconds > 9007199254740991.0 || seconds % 1 != 0) return 0;
        return Int64.fromFloat(seconds) * 1000;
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
        return expireTime == 0 || expireTime <= now;
    }

    public function isRefreshExpired():Bool {
        return isRefreshExpiredAt(Utils.getUnixTimestampMs());
    }

    public function isRefreshExpiredAt(now:NTimestamp):Bool {
        return refreshExpireTime == 0 || refreshExpireTime <= now;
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
