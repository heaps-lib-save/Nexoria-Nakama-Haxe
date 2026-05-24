package nakama.realtime.rtData;

/**
 * A request to join a party.
 * 加入队伍的请求。
 */
typedef NPartyJoinRequest = {
    /** Party identifier of the party being joined. / 要加入的队伍标识符。 */
    var partyId:String;
    /** Presences of users requesting to join. / 请求加入的用户状态列表。 */
    var presences:Array<UserPresence>;
}
