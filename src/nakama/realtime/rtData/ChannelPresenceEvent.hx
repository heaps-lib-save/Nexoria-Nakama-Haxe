package nakama.realtime.rtData;

/**
 * A channel presence update event.
 * 频道用户状态更新事件。
 */
typedef NChannelPresenceEvent = {
    /** Channel ID for this presence event. / 此状态事件所属的频道ID。 */
    var channelId:String;
    /** Users who joined the channel. / 加入频道的用户。 */
    var joins:Array<UserPresence>;
    /** Users who left the channel. / 离开频道的用户。 */
    var leaves:Array<UserPresence>;
    /** Room name if this is a room channel. / 如果是房间频道，则为房间名称。 */
    var roomName:String;
    /** Group ID if this is a group channel. / 如果是群组频道，则为群组ID。 */
    var groupId:String;
    /** First user's ID if this is a direct message channel. / 如果是私聊频道，则为第一个用户的ID。 */
    var userIdOne:String;
    /** Second user's ID if this is a direct message channel. / 如果是私聊频道，则为第二个用户的ID。 */
    var userIdTwo:String;
}
