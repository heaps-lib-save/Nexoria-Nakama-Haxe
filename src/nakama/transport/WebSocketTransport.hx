package nakama.transport;

import nakama.Types.NBytes;
import nakama.Types.NRtTransportType;
import nakama.realtime.RtClientDisconnectInfo;

#if js
import js.html.WebSocket;
import js.html.MessageEvent;
import js.html.CloseEvent;
import js.Browser;
#end

/**
 * WebSocket transport implementation — the main entry point for real-time connections.
 * - On JS target: uses the browser's native WebSocket API.
 * - On sys/hl/cpp targets: delegates to SysWebSocketTransport (sys.net.Socket based).
 *
 * WebSocket 传输实现 — 实时连接的主入口。
 * - JS 平台：使用浏览器原生 WebSocket API。
 * - sys/hl/cpp 平台：委托给 SysWebSocketTransport（基于 sys.net.Socket）。
 */
class WebSocketTransport implements RtTransportInterface {
    /** Called when the connection opens. / 连接成功时调用。 */
    var connectCallback:RtConnectCallback;
    /** Called when the connection closes. / 连接关闭时调用。 */
    var disconnectCallback:RtDisconnectCallback;
    /** Called on transport errors. / 传输错误时调用。 */
    var errorCallback:RtTransportErrorCallback;
    /** Called when a message arrives. / 接收到消息时调用。 */
    var messageCallback:RtMessageCallback;

    /** Activity timeout in ms. 0 = disabled. / 活动超时时间（毫秒）。0 = 禁用。 */
    var activityTimeout:Int;
    /** WebSocket URL. / WebSocket URL。 */
    var url:String;
    /** Transport type (Text or Binary). / 传输类型（文本或二进制）。 */
    var transportType:NRtTransportType;
    /** Whether the transport is currently connected. / 传输层当前是否已连接。 */
    var connected:Bool;
    /** Whether a connection attempt is in progress. / 是否正在进行连接尝试。 */
    var connecting:Bool;

#if js
    /** Browser-native WebSocket instance. / 浏览器原生 WebSocket 实例。 */
    var ws:WebSocket;
#elseif (sys || hxnodejs)
    /** Sys-socket-based WebSocket implementation for non-JS targets. / 非 JS 平台上基于 sys.net.Socket 的 WebSocket 实现。 */
    var sysImpl:SysWebSocketTransport;
#end

    /**
     * Constructor. Initializes internal state and creates the sys implementation if applicable.
     * 构造函数。初始化内部状态，在适用平台上创建 sys 实现。
     */
    public function new() {
        activityTimeout = 0;
        connected = false;
        connecting = false;

#if (sys || hxnodejs)
        sysImpl = new SysWebSocketTransport();
#end
    }

    /** @inheritdoc */
    public function setConnectCallback(callback:RtConnectCallback):Void {
        connectCallback = callback;
#if (sys || hxnodejs)
        sysImpl.setConnectCallback(callback);
#end
    }

    /** @inheritdoc */
    public function setDisconnectCallback(callback:RtDisconnectCallback):Void {
        disconnectCallback = callback;
#if (sys || hxnodejs)
        sysImpl.setDisconnectCallback(callback);
#end
    }

    /** @inheritdoc */
    public function setErrorCallback(callback:RtTransportErrorCallback):Void {
        errorCallback = callback;
#if (sys || hxnodejs)
        sysImpl.setErrorCallback(callback);
#end
    }

    /** @inheritdoc */
    public function setMessageCallback(callback:RtMessageCallback):Void {
        messageCallback = callback;
#if (sys || hxnodejs)
        sysImpl.setMessageCallback(callback);
#end
    }

    /** @inheritdoc */
    public function setActivityTimeout(timeoutMs:Int):Void {
        activityTimeout = timeoutMs;
#if (sys || hxnodejs)
        sysImpl.setActivityTimeout(timeoutMs);
#end
    }

    /** @inheritdoc */
    public function getActivityTimeout():Int {
        return activityTimeout;
    }

    /**
     * Process pending I/O. On JS, WebSocket events are asynchronous, so tick() is a no-op.
     * 处理待处理的 I/O。在 JS 平台上，WebSocket 事件是异步的，因此 tick() 为空操作。
     */
    public function tick():Void {
#if (sys || hxnodejs)
        sysImpl.tick();
#end
        // JS WebSocket events are processed asynchronously by the platform
        // JS 平台 WebSocket 事件由浏览器异步处理
    }

    /**
     * Connect to the given WebSocket URL.
     * On JS: creates a browser WebSocket and wires up onopen/onclose/onerror/onmessage.
     * On sys: delegates to SysWebSocketTransport.
     *
     * 连接到给定的 WebSocket URL。
     * JS 平台：创建浏览器 WebSocket 并绑定 onopen/onclose/onerror/onmessage 事件。
     * sys 平台：委托给 SysWebSocketTransport。
     */
    public function connect(url:String, type:NRtTransportType):Void {
        this.url = url;
        this.transportType = type;
        connecting = true;

#if js
        var previous = ws;
        ws = null;
        connected = false;
        try {
            if (previous != null) previous.close();
            var socket = new WebSocket(url);
            ws = socket;
            socket.onopen = function(event) {
                if (ws != socket || !connecting) return;
                connected = true;
                connecting = false;
                if (connectCallback != null) connectCallback();
            };
            socket.onclose = function(event:CloseEvent) {
                if (ws != socket) return;
                ws = null;
                connected = false;
                connecting = false;
                if (disconnectCallback != null) {
                    var info:RtClientDisconnectInfo = {
                        code: event.code,
                        reason: event.reason,
                        remote: event.wasClean
                    };
                    disconnectCallback(info);
                }
            };
            socket.onerror = function(event) {
                if (ws != socket) return;
                connected = false;
                connecting = false;
                if (errorCallback != null) {
                    errorCallback("WebSocket connection error");
                }
            };
            socket.onmessage = function(event:MessageEvent) {
                if (ws != socket) return;
                if (messageCallback != null) {
                    var data:NBytes = event.data;
                    messageCallback(data);
                }
            };
        } catch (e:Dynamic) {
            connecting = false;
            if (errorCallback != null) {
                errorCallback('Failed to create WebSocket: ${Std.string(e)}');
            }
        }
#elseif (sys || hxnodejs)
        sysImpl.connect(url, type);
#else
        if (errorCallback != null) {
            errorCallback("WebSocket not available on this target.");
        }
#end
    }

    /**
     * Disconnect from the server and clean up.
     * 断开与服务器的连接并清理资源。
     */
    public function disconnect():Void {
#if js
        connected = false;
        connecting = false;
        if (ws != null) {
            ws.close();
        }
#else
#if (sys || hxnodejs)
        sysImpl.disconnect();
#end
        connected = false;
        connecting = false;
#end
    }

    /** @inheritdoc */
    public function isConnected():Bool {
#if (sys || hxnodejs)
        return sysImpl.isConnected();
#else
        return connected;
#end
    }

    /** @inheritdoc */
    public function isConnecting():Bool {
#if (sys || hxnodejs)
        return sysImpl.isConnecting();
#else
        return connecting;
#end
    }

    /**
     * Send data through the WebSocket. Returns false if not connected or on error.
     * 通过 WebSocket 发送数据。未连接或出错时返回 false。
     */
    public function send(data:NBytes):Bool {
#if js
        if (ws != null && connected) {
            try {
                ws.send(data);
                return true;
            } catch (e:Dynamic) {
                return false;
            }
        }
#elseif (sys || hxnodejs)
        return sysImpl.send(data);
#end
        return false;
    }
}
