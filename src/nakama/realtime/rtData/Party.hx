package nakama.realtime.rtData;

/**
 * A party with its members.
 * 包含成员的队伍。
 */
typedef NParty = {
    /** Party identifier. / 队伍标识符。 */
    var party_id:String;
    /** Whether the party is open for new members. / 队伍是否对新人开放。 */
    var open:Bool;
    /** Maximum number of members allowed. / 允许的最大成员数量。 */
    var maxSize:Int;
    /** The current user's own presence in the party. / 当前用户在队伍中的自身状态。 */
    var self:UserPresence;
    /** The party leader's presence. / 队伍队长的状态。 */
    var leader:UserPresence;
    /** All current members of the party. / 队伍的所有当前成员。 */
    var presences:Array<UserPresence>;
}
