package nakama.data;

/**
 * A list of groups with a pagination cursor.
 * 群组列表，包含分页游标。
 */
typedef NGroupList = {
    /** The array of groups. / 群组的数组。 */
    var groups:Array<NGroup>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}
