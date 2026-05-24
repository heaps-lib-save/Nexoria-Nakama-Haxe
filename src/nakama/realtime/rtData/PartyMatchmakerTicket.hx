package nakama.realtime.rtData;

/**
 * A party matchmaker ticket.
 * 队伍匹配器票据。
 */
typedef NPartyMatchmakerTicket = {
    /** Party identifier. / 队伍标识符。 */
    var partyId:String;
    /** The ticket identifier string. / 票据标识符字符串。 */
    var ticket:String;
}
