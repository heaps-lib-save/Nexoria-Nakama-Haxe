package nakama.data;

import nakama.data.ChannelMessage.NChannelMessage;

/**
 * A list of channel messages, with pagination cursors.
 * 频道消息列表，包含分页游标。
 */
typedef NChannelMessageList = {
    /** The array of channel messages. / 频道消息的数组。 */
    var messages:Array<NChannelMessage>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var nextCursor:String;
    /** A cursor for fetching the previous page of results. / 获取上一页结果的游标。 */
    var prevCursor:String;
    /** A cursor that can be cached for future pagination. / 可缓存以供将来分页的游标。 */
    var cacheableCursor:String;
}
