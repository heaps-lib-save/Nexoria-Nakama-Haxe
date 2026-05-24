package nakama.realtime.rtData;

/**
 * A user presence in a real-time session.
 * 实时会话中的用户状态。
 */
typedef UserPresence = {
    /** User identifier. / 用户标识符。 */
    var userId:String;
    /** Session identifier for this connection. / 此连接的会话标识符。 */
    var sessionId:String;
    /** Display name of the user. / 用户的显示名称。 */
    var username:String;
    /** Whether this presence is persistent on the server. / 此状态是否持久化存储在服务器上。 */
    var persistence:Bool;
    /** Status string of the user. / 用户的状态字符串。 */
    var status:String;
}
