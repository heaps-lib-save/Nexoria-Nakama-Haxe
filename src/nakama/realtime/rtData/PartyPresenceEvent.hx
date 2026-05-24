package nakama.realtime.rtData;

/**
 * A party presence update event.
 * 队伍用户状态更新事件。
 */
typedef NPartyPresenceEvent = {
    /** Party identifier. / 队伍标识符。 */
    var partyId:String;
    /** Users who joined the party. / 加入队伍的用户。 */
    var joins:Array<UserPresence>;
    /** Users who left the party. / 离开队伍的用户。 */
    var leaves:Array<UserPresence>;
}
