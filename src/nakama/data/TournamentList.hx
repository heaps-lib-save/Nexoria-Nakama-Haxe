package nakama.data;

/**
 * A list of tournaments with a pagination cursor.
 * 锦标赛列表，包含分页游标。
 */
typedef NTournamentList = {
    /** The array of tournaments. / 锦标赛的数组。 */
    var tournaments:Array<NTournament>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}
