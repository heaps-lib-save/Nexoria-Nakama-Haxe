package nakama.data;

/**
 * The result of an RPC function call.
 * RPC 函数调用的结果。
 */
typedef NRpc = {
    /** The RPC function identifier. / RPC 函数的标识符。 */
    var id:String;
    /** The payload / response data from the function (JSON-encoded). / 函数返回的有效负载/响应数据（JSON 编码）。 */
    var payload:String;
    /** An HTTP key used to invoke the RPC via REST. / 用于通过 REST 调用此 RPC 的 HTTP 密钥。 */
    var httpKey:String;
}
