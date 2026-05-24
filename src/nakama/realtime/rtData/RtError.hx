package nakama.realtime.rtData;

/**
 * Error codes for real-time operations.
 * 实时操作的错误代码。
 */
enum RtErrorCode {
    /** Unknown error. / 未知错误。 */
    UNKNOWN;
    /** Connection error. / 连接错误。 */
    CONNECT_ERROR;
    /** Transport error. / 传输错误。 */
    TRANSPORT_ERROR;
    /** Client disconnected. / 客户端已断开连接。 */
    DISCONNECTED;
    /** Runtime exception occurred. / 发生运行时异常。 */
    RUNTIME_EXCEPTION;
    /** Unrecognized payload received. / 接收到无法识别的载荷。 */
    UNRECOGNIZED_PAYLOAD;
    /** Missing payload in message. / 消息中缺少载荷。 */
    MISSING_PAYLOAD;
    /** Bad input provided. / 提供了错误的输入。 */
    BAD_INPUT;
    /** Match not found. / 未找到匹配。 */
    MATCH_NOT_FOUND;
    /** Match join request rejected. / 加入匹配的请求被拒绝。 */
    MATCH_JOIN_REJECTED;
    /** Runtime function not found. / 未找到运行时函数。 */
    RUNTIME_FUNCTION_NOT_FOUND;
    /** Runtime function threw an exception. / 运行时函数抛出异常。 */
    RUNTIME_FUNCTION_EXCEPTION;
}

/**
 * A real-time error.
 * 实时错误。
 */
typedef NRtError = {
    /** Error code categorizing the failure. / 分类错误的错误代码。 */
    var code:RtErrorCode;
    /** Human-readable error message. / 人类可读的错误消息。 */
    var message:String;
    /** Additional context as key-value pairs. / 键值对形式的附加上下文信息。 */
    var context:Map<String, String>;
}
