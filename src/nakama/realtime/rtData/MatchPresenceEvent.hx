package nakama.realtime.rtData;

/**
 * A match presence update event.
 * 匹配用户状态更新事件。
 */
typedef NMatchPresenceEvent = {
    /** Match identifier. / 匹配标识符。 */
    var matchId:String;
    /** Users who joined the match. / 加入匹配的用户。 */
    var joins:Array<UserPresence>;
    /** Users who left the match. / 离开匹配的用户。 */
    var leaves:Array<UserPresence>;
}
