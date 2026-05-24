package nakama.data;

import nakama.Types.NFriendState;

/**
 * A friend of the current user.
 * 当前用户的一位好友。
 */
typedef NFriend = {
    /** The user profile of the friend. / 好友的用户个人资料。 */
    var user:NUser;
    /** The friendship state (e.g. friend, invite sent, etc.). / 好友状态（例如：好友、已发送邀请等）。 */
    var state:NFriendState;
    /** The UNIX time when the friendship was last updated. / 好友关系最后更新时的 UNIX 时间戳。 */
    var updateTime:Int;
    /** Additional metadata for the friendship. / 好友关系的附加元数据。 */
    var metadata:String;
}
