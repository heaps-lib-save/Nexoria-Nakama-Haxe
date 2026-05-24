package nakama;

import nakama.transport.*;

/**
 * Factory functions for creating Nakama client instances.
 * 创建 Nakama 客户端实例的工厂函数。
 */
class ClientFactory {
    /**
     * Creates a default REST client using the built-in HTTP transport.
     * 使用内置 HTTP 传输创建默认 REST 客户端。
     *
     * @param parameters Connection and auth parameters. / 连接与认证参数。
     * @return A ready-to-use ClientInterface. / 可立即使用的 ClientInterface。
     */
    public static function createDefaultClient(parameters:ClientParameters):ClientPtr {
        var httpTransport = new HttpTransport();
        return createRestClient(parameters, httpTransport);
    }

    /**
     * Creates a REST client with a custom HTTP transport.
     * 使用自定义 HTTP 传输创建 REST 客户端。
     *
     * @param parameters Connection and auth parameters. / 连接与认证参数。
     * @param httpTransport Custom HTTP transport (uses default if null). / 自定义 HTTP 传输（为 null 则使用默认）。
     * @return A ready-to-use ClientInterface. / 可立即使用的 ClientInterface。
     */
    public static function createRestClient(parameters:ClientParameters, ?httpTransport:HttpTransportInterface):ClientPtr {
        if (httpTransport == null) {
            httpTransport = new HttpTransport();
        }
        return new Client(parameters, httpTransport);
    }

    /**
     * Creates a standalone default HTTP transport.
     * 创建独立的默认 HTTP 传输层实例。
     */
    public static function createDefaultHttpTransport():HttpTransportInterface {
        return new HttpTransport();
    }
}
