package nakama.realtime.rtData;

/**
 * An acknowledgement of a chat message.
 * 聊天消息的确认回执。
 */
typedef NChannelMessageAck = {
    /** Channel ID the message belongs to. / 消息所属的频道ID。 */
    var channelId:String;
    /** Unique message identifier. / 唯一消息标识符。 */
    var messageId:String;
    /** Username of the message sender. / 消息发送者的用户名。 */
    var username:String;
    /** Server response code for the message. / 服务器对消息的响应代码。 */
    var code:Int;
    /** Timestamp when the message was created. / 消息创建的时间戳。 */
    var createTime:Int;
    /** Timestamp when the message was last updated. / 消息最后更新的时间戳。 */
    var updateTime:Int;
    /** Whether the message is persisted on the server. / 消息是否持久化存储在服务器上。 */
    var persistent:Bool;
    /** Room name if this is a room channel. / 如果是房间频道，则为房间名称。 */
    var roomName:String;
    /** Group ID if this is a group channel. / 如果是群组频道，则为群组ID。 */
    var groupId:String;
    /** First user's ID if this is a direct message channel. / 如果是私聊频道，则为第一个用户的ID。 */
    var userIdOne:String;
    /** Second user's ID if this is a direct message channel. / 如果是私聊频道，则为第二个用户的ID。 */
    var userIdTwo:String;
}
