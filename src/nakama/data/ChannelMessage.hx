package nakama.data;

/**
 * A chat channel message.
 * 聊天频道中的一条消息。
 */
typedef NChannelMessage = {
    /** The ID of the channel this message belongs to. / 此消息所属频道的 ID。 */
    var channelId:String;
    /** The unique message identifier. / 消息的唯一标识符。 */
    var messageId:String;
    /** The message code (used for custom message types). / 消息代码（用于自定义消息类型）。 */
    var code:Int;
    /** The ID of the user who sent the message. / 发送消息的用户 ID。 */
    var senderId:String;
    /** The username of the sender. / 发送者的用户名。 */
    var username:String;
    /** The message content body. / 消息内容正文。 */
    var content:String;
    /** The UNIX time when the message was created. / 消息创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** The UNIX time when the message was last updated. / 消息最后更新时的 UNIX 时间戳。 */
    var updateTime:Int;
    /** Whether the message is stored persistently. / 消息是否持久保存。 */
    var persistent:Bool;
    /** The name of the chat room (for room channels). / 聊天室名称（用于房间频道）。 */
    var roomName:String;
    /** The ID of the group that owns this channel. / 拥有此频道的群组 ID。 */
    var groupId:String;
    /** The first user ID in a direct message channel. / 私聊频道中的第一个用户 ID。 */
    var userIdOne:String;
    /** The second user ID in a direct message channel. / 私聊频道中的第二个用户 ID。 */
    var userIdTwo:String;
}
