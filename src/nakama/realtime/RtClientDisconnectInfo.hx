package nakama.realtime;

/**
 * Close code constants for interpreting RtClientDisconnectInfo.code.
 * Matches the close codes defined in RFC 6455 and Nakama-specific codes.
 */
abstract DisconnectCode(Int) from Int to Int {
    /** Normal closure; the connection successfully completed. */
    public static inline var NORMAL_CLOSURE:Int = 1000;
    /** The endpoint is going away. */
    public static inline var GOING_AWAY:Int = 1001;
    /** Protocol error. */
    public static inline var PROTOCOL_ERROR:Int = 1002;
    /** Received data type not supported. */
    public static inline var UNSUPPORTED_DATA:Int = 1003;
    /** No status received (reserved, never sent). */
    public static inline var NO_STATUS_RCVD:Int = 1005;
    /** Connection closed abnormally without close frame. */
    public static inline var ABNORMAL_CLOSURE:Int = 1006;
    /** Invalid payload data in a frame. */
    public static inline var INVALID_FRAME_PAYLOAD_DATA:Int = 1007;
    /** Policy violation. */
    public static inline var POLICY_VIOLATION:Int = 1008;
    /** Message too big. */
    public static inline var MESSAGE_TOO_BIG:Int = 1009;
    /** Mandatory extension not negotiated. */
    public static inline var MANDATORY_EXT:Int = 1010;
    /** Internal server error. */
    public static inline var INTERNAL_SERVER_ERROR:Int = 1011;
    /** TLS handshake failure. */
    public static inline var TLS_HANDSHAKE:Int = 1015;
    /** Heartbeat timeout (Nakama-specific). */
    public static inline var HEARTBEAT_FAILURE:Int = 4000;
    /** Transport-level error (Nakama-specific). */
    public static inline var TRANSPORT_ERROR:Int = 4001;
}

/**
 * Information about a disconnection from the server.
 */
typedef RtClientDisconnectInfo = {
    var code:Int;
    var reason:String;
    var remote:Bool;
}
