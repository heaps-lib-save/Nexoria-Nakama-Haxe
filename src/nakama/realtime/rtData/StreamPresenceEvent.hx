package nakama.realtime.rtData;

/**
 * A stream presence update event.
 * 流用户状态更新事件。
 */
typedef NStreamPresenceEvent = {
    /** The stream this presence event belongs to. / 此状态事件所属的流。 */
    var stream:NStream;
    /** Users who joined the stream. / 加入流的用户。 */
    var joins:Array<UserPresence>;
    /** Users who left the stream. / 离开流的用户。 */
    var leaves:Array<UserPresence>;
}
