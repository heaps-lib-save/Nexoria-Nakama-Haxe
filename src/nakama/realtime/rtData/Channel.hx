package nakama.realtime.rtData;

/**
 * A real-time chat channel.
 * 实时聊天频道。
 */
typedef NChannel = {
    /** Channel identifier. / 频道标识符。 */
    var id:String;
    /** Users currently present in this channel. / 当前在此频道中的用户。 */
    var presences:Array<UserPresence>;
    /** The current user's own presence in this channel. / 当前用户在此频道中的自身状态。 */
    var self:UserPresence;
    /** The room name if this is a room channel. / 如果是房间频道，则为房间名称。 */
    var roomName:String;
    /** The group ID if this is a group channel. / 如果是群组频道，则为群组ID。 */
    var groupId:String;
    /** First user's ID if this is a direct message channel. / 如果是私聊频道，则为第一个用户的ID。 */
    var userIdOne:String;
    /** Second user's ID if this is a direct message channel. / 如果是私聊频道，则为第二个用户的ID。 */
    var userIdTwo:String;
}
