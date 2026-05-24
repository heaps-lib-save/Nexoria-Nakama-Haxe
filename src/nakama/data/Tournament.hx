package nakama.data;

/**
 * A tournament on the Nakama server.
 * Nakama 服务器上的一个锦标赛。
 */
typedef NTournament = {
    /** The unique tournament identifier. / 锦标赛的唯一标识符。 */
    var id:String;
    /** The title / name of the tournament. / 锦标赛的标题/名称。 */
    var title:String;
    /** A description of the tournament. / 锦标赛的描述。 */
    var description:String;
    /** The tournament category (used for grouping). / 锦标赛的类别（用于分组）。 */
    var category:Int;
    /** The sort order used to rank results. / 用于对结果排名的排序顺序。 */
    var sortOrder:Int;
    /** The current number of participants. / 当前参与者的数量。 */
    var size:Int;
    /** The maximum number of participants allowed. / 允许的最大参与者数量。 */
    var maxSize:Int;
    /** The maximum number of score submissions per participant. / 每位参与者允许提交的最大分数数量。 */
    var maxNumScore:Int;
    /** Whether new participants can still enter. / 新参与者是否仍可加入。 */
    var canEnter:Bool;
    /** The UNIX time when the tournament was created. / 锦标赛创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** The UNIX time when the tournament starts. / 锦标赛开始时的 UNIX 时间戳。 */
    var startTime:Int;
    /** The UNIX time when the tournament ends. / 锦标赛结束时的 UNIX 时间戳。 */
    var endTime:Int;
    /** The UNIX time when the tournament stops being active (grace period end). / 锦标赛停止活跃的 UNIX 时间戳（宽限期结束）。 */
    var endActive:Int;
    /** The UNIX time when the tournament next resets. / 锦标赛下次重置的 UNIX 时间戳。 */
    var nextReset:Int;
    /** The duration of the tournament in seconds. / 锦标赛的持续时间（秒）。 */
    var duration:Int;
    /** The UNIX time when the tournament becomes active (can start accepting scores). / 锦标赛变为活跃的 UNIX 时间戳（可开始接受分数）。 */
    var startActive:Int;
    /** Additional metadata for the tournament. / 锦标赛的附加元数据。 */
    var metadata:String;
}
