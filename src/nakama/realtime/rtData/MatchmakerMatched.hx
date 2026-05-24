package nakama.realtime.rtData;

/**
 * A user matched via the matchmaker.
 * 通过匹配器匹配到的用户。
 */
typedef NMatchmakerUser = {
    /** User presence information. / 用户状态信息。 */
    var presence:UserPresence;
    /** Party ID if the user is in a party. / 如果用户在队伍中，则为队伍ID。 */
    var partyId:String;
    /** String-based matchmaker properties. / 基于字符串的匹配器属性。 */
    var stringProperties:Map<String, String>;
    /** Numeric matchmaker properties. / 数值型匹配器属性。 */
    var numericProperties:Map<String, Float>;
}

/**
 * A successful matchmaker match result.
 * 匹配器成功匹配的结果。
 */
typedef NMatchmakerMatched = {
    /** Matchmaker ticket that was fulfilled. / 已完成的匹配器票据。 */
    var ticket:String;
    /** The match ID the users are assigned to, or empty if not yet created. / 用户被分配到的匹配ID，如果尚未创建则为空。 */
    var matchId:String;
    /** Token for joining the match. / 用于加入匹配的令牌。 */
    var token:String;
    /** All users matched together. / 一起匹配到的所有用户。 */
    var users:Array<NMatchmakerUser>;
    /** The current user's own matchmaker entry. / 当前用户自身的匹配器条目。 */
    var self:NMatchmakerUser;
}
