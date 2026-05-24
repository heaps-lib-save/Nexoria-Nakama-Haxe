package nakama.realtime.rtData;

/**
 * Stream data sent from the server.
 * 服务器发送的流数据。
 */
typedef NStreamData = {
    /** The stream this data belongs to. / 此数据所属的流。 */
    var stream:NStream;
    /** Presence of the user who sent the data. / 发送数据的用户状态。 */
    var sender:UserPresence;
    /** The raw data payload as a string. / 原始数据载荷，以字符串形式表示。 */
    var data:String;
}
