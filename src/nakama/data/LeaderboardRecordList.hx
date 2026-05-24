package nakama.data;

/**
 * A list of leaderboard records with pagination cursors.
 * 排行榜记录列表，包含分页游标。
 */
typedef NLeaderboardRecordList = {
    /** The array of leaderboard records. / 排行榜记录的数组。 */
    var records:Array<NLeaderboardRecord>;
    /** The array of records belonging to the current owner. / 属于当前拥有者的记录数组。 */
    var ownerRecords:Array<NLeaderboardRecord>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var nextCursor:String;
    /** A cursor for fetching the previous page of results. / 获取上一页结果的游标。 */
    var prevCursor:String;
}
