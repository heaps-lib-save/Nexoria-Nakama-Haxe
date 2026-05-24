package nakama.realtime.rtData;

/**
 * A real-time stream descriptor.
 * 实时流描述符。
 */
typedef NStream = {
    /** Stream mode identifying the stream type. / 标识流类型的流模式。 */
    var mode:Int;
    /** Primary subject of the stream (e.g. match ID). / 流的主要主题（例如匹配ID）。 */
    var subject:String;
    /** Secondary context within the subject. / 主题内的二级上下文。 */
    var subcontext:String;
    /** Human-readable label for the stream. / 流的人类可读标签。 */
    var label:String;
}
