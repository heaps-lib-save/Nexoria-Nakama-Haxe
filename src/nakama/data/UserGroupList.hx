package nakama.data;

/**
 * A list of groups that a user is a member of, with a pagination cursor.
 * 用户所属群组的列表，包含分页游标。
 */
typedef NUserGroupList = {
    /** The array of user groups. / 用户群组的数组。 */
    var userGroups:Array<NUserGroup>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}
