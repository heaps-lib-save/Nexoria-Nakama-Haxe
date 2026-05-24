package nakama.data;

/**
 * A group in the Nakama server.
 * Nakama 服务器中的一个群组。
 */
typedef NGroup = {
    /** The unique group identifier. / 群组的唯一标识符。 */
    var id:String;
    /** The ID of the user who created the group. / 创建群组的用户 ID。 */
    var creatorId:String;
    /** The display name of the group. / 群组的显示名称。 */
    var name:String;
    /** A description of the group. / 群组的描述。 */
    var description:String;
    /** The language tag for the group (e.g. "en", "zh"). / 群组的语言标签（例如："en"、"zh"）。 */
    var lang:String;
    /** Additional metadata for the group. / 群组的附加元数据。 */
    var metadata:String;
    /** The URL of the group's avatar image. / 群组头像图片的 URL。 */
    var avatarUrl:String;
    /** Whether the group is open for anyone to join. / 群组是否对所有人开放加入。 */
    var open:Bool;
    /** The number of edges (members) in the group. / 群组中的边（成员）数量。 */
    var edgeCount:Int;
    /** The maximum number of members allowed. / 允许的最大成员数量。 */
    var maxCount:Int;
    /** The UNIX time when the group was created. / 群组创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** The UNIX time when the group was last updated. / 群组最后更新时的 UNIX 时间戳。 */
    var updateTime:Int;
}
