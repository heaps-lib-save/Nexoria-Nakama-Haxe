package nakama.data;

/**
 * A notification in the Nakama server.
 * Nakama 服务器中的一条通知。
 */
typedef NNotification = {
    /** The unique notification identifier. / 通知的唯一标识符。 */
    var id:String;
    /** The subject / title of the notification. / 通知的主题/标题。 */
    var subject:String;
    /** The content body of the notification (JSON-encoded). / 通知的内容正文（JSON 编码）。 */
    var content:String;
    /** A code used to categorize the notification type. / 用于对通知类型进行分类的代码。 */
    var code:Int;
    /** The ID of the user who sent the notification. / 发送通知的用户 ID。 */
    var senderId:String;
    /** The UNIX time when the notification was created. / 通知创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** Whether the notification is stored persistently. / 通知是否持久保存。 */
    var persistent:Bool;
}
