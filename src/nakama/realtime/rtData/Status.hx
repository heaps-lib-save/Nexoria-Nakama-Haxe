package nakama.realtime.rtData;

/**
 * The status of a set of users.
 * 一组用户的状态。
 */
typedef NStatus = {
    /** List of user presences and their statuses. / 用户状态及其状态信息列表。 */
    var presences:Array<UserPresence>;
}
