package nakama.data;

import nakama.realtime.rtData.UserPresence;

/**
 * A multiplayer match.
 * 一个多人游戏比赛。
 */
typedef NMatch = {
    /** The unique match identifier. / 比赛的唯一标识符。 */
    var matchId:String;
    /** Whether this match is authoritative (server-managed). / 此比赛是否为权威模式（由服务器管理）。 */
    var authoritative:Bool;
    /** A label for the match (can be used for filtering). / 比赛的标签（可用于筛选）。 */
    var label:String;
    /** The current number of players in the match. / 比赛中当前的玩家数量。 */
    var size:Int;
    /** The list of user presences currently in the match. / 当前在比赛中的用户在线状态列表。 */
    var presences:Array<UserPresence>;
    /** The current user's own presence in the match. / 当前用户自己在比赛中的在线状态。 */
    var self:UserPresence;
}
