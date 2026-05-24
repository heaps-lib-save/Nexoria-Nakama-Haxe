package nakama.data;

/**
 * A list of users belonging to a group, with a pagination cursor.
 * 属于某个群组的用户列表，包含分页游标。
 */
typedef NGroupUserList = {
    /** The array of group users. / 群组用户的数组。 */
    var groupUsers:Array<NGroupUser>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}
