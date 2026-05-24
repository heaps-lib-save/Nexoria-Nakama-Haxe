package nakama;

/**
 * Error information returned by REST API calls.
 * REST API 调用返回的错误信息。
 */
typedef NError = {
    /** Human-readable error message. / 可读的错误消息。 */
    var message:String;
    /** Machine-readable error code. / 机器可读的错误码。 */
    var code:ErrorCode;
}

/**
 * Convert an ErrorCode to its string representation.
 * 将 ErrorCode 转换为字符串表示。
 */
function errorCodeToString(code:ErrorCode):String {
    return switch (code) {
        case Unknown: "Unknown";
        case NotFound: "NotFound";
        case AlreadyExists: "AlreadyExists";
        case InvalidArgument: "InvalidArgument";
        case Unauthenticated: "Unauthenticated";
        case PermissionDenied: "PermissionDenied";
        case ConnectionError: "ConnectionError";
        case InternalError: "InternalError";
        case CancelledByUser: "CancelledByUser";
    }
}

/**
 * Format an NError as a string for logging.
 * 将 NError 格式化为日志字符串。
 */
function errorToString(error:NError):String {
    return '${errorCodeToString(error.code)}: ${error.message}';
}
