package nakama.data;

import nakama.Types.NUserGroupState;

/**
 * A group that a user is a member of, including membership state.
 * 用户所属的群组，包含成员状态。
 */
typedef NUserGroup = {
    /** The group data. / 群组数据。 */
    var group:NGroup;
    /** The user's membership state within the group (e.g. admin, member, etc.). / 用户在群组中的成员状态（例如：管理员、成员等）。 */
    var state:NUserGroupState;
}
