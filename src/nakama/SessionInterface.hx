package nakama;

/**
 * Session interface for a user authenticated with the Nakama server.
 * Use this to access auth tokens, user identity, and expiration state.
 *
 * Nakama 服务端认证后的会话接口。
 * 用于获取 auth token、用户身份和过期状态。
 */
interface SessionInterface {
    /** The JWT auth token for this session. / 此会话的 JWT 认证 token。 */
    function getAuthToken():String;

    /** The refresh token used to extend session lifetime. / 用于延长会话寿命的刷新 token。 */
    function getRefreshToken():String;

    /** True if the account was just created during this auth. / 本次认证刚创建了账号。 */
    function isCreated():Bool;

    /** The username of the authenticated user. / 已认证用户的用户名。 */
    function getUsername():String;

    /** The unique user ID. / 用户唯一 ID。 */
    function getUserId():String;

    /** Timestamp (ms) when the session was created. / 会话创建时的毫秒时间戳。 */
    function getCreateTime():NTimestamp;

    /** Timestamp (ms) when the session will expire. / 会话过期时的毫秒时间戳。 */
    function getExpireTime():NTimestamp;

    /** True if the auth token has expired. / 认证 token 是否已过期。 */
    function isExpired():Bool;

    /**
     * Check if the auth token has expired at a given time.
     * @param now The time to compare against, from Utils.getUnixTimestampMs().
     *
     * 检查认证 token 在给定时间是否已过期。
     * @param now 要比较的时间，来自 Utils.getUnixTimestampMs()。
     */
    function isExpiredAt(now:NTimestamp):Bool;

    /** True if the refresh token has expired. / 刷新 token 是否已过期。 */
    function isRefreshExpired():Bool;

    /**
     * Check if the refresh token has expired at a given time.
     * 检查刷新 token 在给定时间是否已过期。
     */
    function isRefreshExpiredAt(now:NTimestamp):Bool;

    /** Get all session variables set during auth. / 获取认证时设置的所有会话变量。 */
    function getVariables():NStringMap;

    /** Get a specific session variable by name. / 按名称获取指定的会话变量。 */
    function getVariable(name:String):String;
}

typedef SessionPtr = SessionInterface;
