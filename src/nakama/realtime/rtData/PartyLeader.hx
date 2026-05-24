package nakama.realtime.rtData;

/**
 * A new party leader notification.
 * 新队伍队长的通知。
 */
typedef NPartyLeader = {
    /** Party identifier. / 队伍标识符。 */
    var partyId:String;
    /** Presence of the new party leader. / 新队伍队长的状态。 */
    var presence:UserPresence;
}
