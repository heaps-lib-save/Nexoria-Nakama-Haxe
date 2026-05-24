package nakama.realtime.rtData;

/**
 * A status presence update event.
 * 状态用户更新事件。
 */
typedef NStatusPresenceEvent = {
    /** Users who came online or updated their status. / 上线或更新状态的用户。 */
    var joins:Array<UserPresence>;
    /** Users who went offline. / 下线的用户。 */
    var leaves:Array<UserPresence>;
}
