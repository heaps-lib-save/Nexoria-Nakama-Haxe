package nakama.data;

/**
 * A user profile in the Nakama server.
 * Nakama 服务器中的用户个人资料。
 */
typedef NUser = {
    /** The unique user identifier. / 用户的唯一标识符。 */
    var id:String;
    /** The unique username (used for login). / 唯一的用户名（用于登录）。 */
    var username:String;
    /** The display name shown to other users. / 向其他用户展示的显示名称。 */
    var displayName:String;
    /** The URL of the user's avatar image. / 用户头像图片的 URL。 */
    var avatarUrl:String;
    /** The language tag for the user (e.g. "en", "zh"). / 用户的语言标签（例如："en"、"zh"）。 */
    var lang:String;
    /** The user's location (e.g. country code). / 用户的位置（例如：国家代码）。 */
    var location:String;
    /** The user's timezone (e.g. "UTC+8"). / 用户的时区（例如："UTC+8"）。 */
    var timeZone:String;
    /** Additional metadata about the user (JSON-encoded). / 用户的附加元数据（JSON 编码）。 */
    var metadata:String;
    /** The user's Facebook ID (if linked). / 用户的 Facebook ID（若已关联）。 */
    var facebookId:String;
    /** The user's Google ID (if linked). / 用户的 Google ID（若已关联）。 */
    var googleId:String;
    /** The user's Game Center ID (if linked). / 用户的 Game Center ID（若已关联）。 */
    var gameCenterId:String;
    /** The user's Apple ID (if linked). / 用户的 Apple ID（若已关联）。 */
    var appleId:String;
    /** The user's Steam ID (if linked). / 用户的 Steam ID（若已关联）。 */
    var steamId:String;
    /** Whether the user is currently online. / 用户当前是否在线。 */
    var online:Bool;
    /** The number of edges (friends) the user has. / 用户的边（好友）数量。 */
    var edgeCount:Int;
    /** The UNIX time when the user was created. / 用户创建时的 UNIX 时间戳。 */
    var createdAt:Int;
    /** The UNIX time when the user was last updated. / 用户最后更新时的 UNIX 时间戳。 */
    var updatedAt:Int;
}
