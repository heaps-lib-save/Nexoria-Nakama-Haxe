package nakama.data;

/**
 * A record on a leaderboard.
 * 排行榜上的一条记录。
 */
typedef NLeaderboardRecord = {
    /** The ID of the leaderboard this record belongs to. / 此记录所属排行榜的 ID。 */
    var leaderboardId:String;
    /** The ID of the user who owns this record. / 拥有此记录的用户 ID。 */
    var ownerId:String;
    /** The username of the record owner. / 记录拥有者的用户名。 */
    var username:String;
    /** The primary score value (64-bit integer). / 主要分数值（64 位整数）。 */
    var score:haxe.Int64;
    /** The secondary score / subscore value (64-bit integer). / 次要分数/子分数值（64 位整数）。 */
    var subscore:haxe.Int64;
    /** The number of scores submitted by this owner. / 此拥有者提交的分数数量。 */
    var numScore:Int;
    /** The maximum number of scores allowed for this record. / 此记录允许的最大分数数量。 */
    var maxNumScore:Int;
    /** Additional metadata for the record. / 记录的附加元数据。 */
    var metadata:String;
    /** The UNIX time when the record was created. / 记录创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** The UNIX time when the record was last updated. / 记录最后更新时的 UNIX 时间戳。 */
    var updateTime:Int;
    /** The UNIX time when the record expires. / 记录过期时的 UNIX 时间戳。 */
    var expiryTime:Int;
    /** The rank position of this record on the leaderboard. / 此记录在排行榜上的排名位置。 */
    var rank:Int;
}
