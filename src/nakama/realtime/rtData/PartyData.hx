package nakama.realtime.rtData;

/**
 * Party data sent from or to the server.
 * 发送到服务器或从服务器接收的队伍数据。
 */
typedef NPartyData = {
    /** Party identifier. / 队伍标识符。 */
    var partyId:String;
    /** Presence of the user who sent the data. / 发送数据的用户状态。 */
    var presence:UserPresence;
    /** Operation code specifying the data type/action. / 指定数据类型/操作的操作码。 */
    var opCode:haxe.Int64;
    /** The raw data payload as a string. / 原始数据载荷，以字符串形式表示。 */
    var data:String;
}
