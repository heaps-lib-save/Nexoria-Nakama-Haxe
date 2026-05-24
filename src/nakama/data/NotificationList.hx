package nakama.data;

/**
 * A list of notifications with a cacheable pagination cursor.
 * 通知列表，包含可缓存的分页游标。
 */
typedef NNotificationList = {
    /** The array of notifications. / 通知的数组。 */
    var notifications:Array<NNotification>;
    /** A cursor that can be cached for fetching the next page of results. / 可缓存以供获取下一页结果的游标。 */
    var cacheableCursor:String;
}
