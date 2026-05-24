package nakama.transport;

import nakama.Types.NStringMap;
import nakama.Types.NHttpReqMethod;

/**
 * HTTP request structure.
 * Represents a full HTTP request with method, headers, query args, path, and body.
 *
 * HTTP 请求结构体。
 * 表示一个完整的 HTTP 请求，包含方法、请求头、查询参数、路径和请求体。
 */
typedef NHttpRequest = {
    /** HTTP method (GET, POST, PUT, DELETE). / HTTP 方法（GET、POST、PUT、DELETE）。 */
    var method:NHttpReqMethod;
    /** Request headers. / 请求头。 */
    var headers:NStringMap;
    /** URL query arguments. / URL 查询参数。 */
    var queryArgs:NStringMap;
    /** Request path (e.g. "/v2/account"). / 请求路径（例如 "/v2/account"）。 */
    var path:String;
    /** Request body as a string. / 请求体字符串。 */
    var body:String;
}

/**
 * HTTP response structure.
 * Returned to the caller after an HTTP request completes.
 *
 * HTTP 响应结构体。
 * HTTP 请求完成后返回给调用方。
 */
typedef NHttpResponse = {
    /** HTTP status code (e.g. 200, 404, 500). / HTTP 状态码（例如 200、404、500）。 */
    var statusCode:Int;
    /** Response body as a string. / 响应体字符串。 */
    var body:String;
    /** Error message if the request failed (empty on success). / 错误消息（成功时为空字符串）。 */
    var errorMessage:String;
}

/**
 * Internal HTTP status codes for transport-level errors.
 * These codes are outside the standard HTTP range to distinguish transport errors
 * from server responses.
 *
 * 传输层错误的内部 HTTP 状态码。
 * 这些状态码不在标准 HTTP 范围内，用于区分传输错误与服务器响应。
 */
extern class InternalStatusCodes {
    /** Connection error (e.g. DNS failure, refused). / 连接错误（例如 DNS 解析失败、连接被拒绝）。 */
    public static inline var CONNECTION_ERROR:Int = 600;
    /** Transport not initialized before use. / 传输层尚未初始化。 */
    public static inline var NOT_INITIALIZED_ERROR:Int = 601;
    /** Request was cancelled by the user. / 请求被用户取消。 */
    public static inline var CANCELLED_BY_USER:Int = 602;
    /** Internal transport error. / 内部传输错误。 */
    public static inline var INTERNAL_TRANSPORT_ERROR:Int = 603;
}

/**
 * Callback type for HTTP response. Invoked once per request with the response object.
 * HTTP 响应回调类型。每个请求完成时调用，传入响应对象。
 */
typedef NHttpResponseCallback = NHttpResponse->Void;

/**
 * HTTP transport interface for Nakama client.
 * Provides methods to configure the base URI, timeout, send requests, and cancel pending requests.
 * Implementations should handle the underlying HTTP networking for a given platform.
 *
 * Nakama 客户端的 HTTP 传输接口。
 * 提供设置基础 URI、超时时间、发送请求以及取消待处理请求的方法。
 * 各平台实现应处理底层的 HTTP 网络通信。
 */
interface HttpTransportInterface {
    /** Set the base URI for all requests (e.g. "http://127.0.0.1:7350"). / 设置所有请求的基础 URI。 */
    function setBaseUri(uri:String):Void;
    /** Set the request timeout in milliseconds. / 设置请求超时时间（毫秒）。 */
    function setTimeout(time:Int):Void;
    /** Process pending requests (tick-based model). Called each frame. / 处理待处理请求（基于 tick 模型），每帧调用。 */
    function tick():Void;
    /** Enqueue an HTTP request. The callback is invoked when the response arrives or on error. / 入队一个 HTTP 请求。响应到达或出错时调用回调。 */
    function request(req:NHttpRequest, callback:NHttpResponseCallback):Void;
    /** Cancel all pending requests immediately. / 立即取消所有待处理请求。 */
    function cancelAllRequests():Void;
}

/**
 * Pointer / reference type for the HTTP transport interface.
 * HTTP 传输接口的指针/引用类型。
 */
typedef HttpTransportPtr = HttpTransportInterface;
