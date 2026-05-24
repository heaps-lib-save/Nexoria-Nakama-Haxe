package nakama.data;

/**
 * A list of tournament records with pagination cursors.
 * 锦标赛记录列表，包含分页游标。
 */
typedef NTournamentRecordList = {
    /** The array of tournament records (leaderboard entries). / 锦标赛记录（排行榜条目）的数组。 */
    var records:Array<NLeaderboardRecord>;
    /** The array of records belonging to the current owner. / 属于当前拥有者的记录数组。 */
    var ownerRecords:Array<NLeaderboardRecord>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var nextCursor:String;
    /** A cursor for fetching the previous page of results. / 获取上一页结果的游标。 */
    var prevCursor:String;
}
