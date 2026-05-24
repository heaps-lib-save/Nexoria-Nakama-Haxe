package nakama;

/**
 * Configuration parameters for creating a Nakama client.
 * 创建 Nakama 客户端所需的配置参数。
 */
typedef ClientParameters = {
    /** Server key for authentication without a session. Default: "defaultkey". / 无会话时的服务端认证密钥。默认 "defaultkey"。 */
    var serverKey:String;
    /** Server host address. Default: "127.0.0.1". / 服务器主机地址。默认 "127.0.0.1"。 */
    var host:String;
    /** Server port. Default: 7350 for HTTP, 443 for HTTPS. / 服务器端口。HTTP 默认 7350，HTTPS 默认 443。 */
    var port:Int;
    /** Whether to use SSL/TLS. / 是否启用 SSL/TLS。 */
    var ssl:Bool;
    /** Request timeout in milliseconds. Negative value = use default. / 请求超时（毫秒）。负值使用默认值。 */
    var timeoutMs:Int;
}
