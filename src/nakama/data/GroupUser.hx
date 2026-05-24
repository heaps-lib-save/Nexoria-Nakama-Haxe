package nakama.data;

import nakama.Types.NUserGroupState;

/**
 * A user who is a member of a group.
 * 属于某个群组成员的用户。
 */
typedef NGroupUser = {
    /** The user profile. / 用户个人资料。 */
    var user:NUser;
    /** The user's membership state within the group (e.g. admin, member, etc.). / 用户在群组中的成员状态（例如：管理员、成员等）。 */
    var state:NUserGroupState;
}
