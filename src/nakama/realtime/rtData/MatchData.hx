package nakama.realtime.rtData;

/**
 * Match data sent from the server.
 * 服务器发送的匹配数据。
 */
typedef NMatchData = {
    /** Match identifier. / 匹配标识符。 */
    var matchId:String;
    /** Presence of the user who sent the data. / 发送数据的用户状态。 */
    var presence:UserPresence;
    /** Operation code specifying the data type/action. / 指定数据类型/操作的操作码。 */
    var opCode:haxe.Int64;
    /** The raw data payload as a string. / 原始数据载荷，以字符串形式表示。 */
    var data:String;
}
