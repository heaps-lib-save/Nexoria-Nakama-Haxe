package nakama.transport;

#if (sys || hxnodejs)

import nakama.Types.NBytes;
import nakama.Types.NRtTransportType;
import nakama.realtime.RtClientDisconnectInfo;
import nakama.realtime.RtClientDisconnectInfo.DisconnectCode;
import sys.net.Socket;
import sys.net.Host;
import haxe.io.Bytes;
import haxe.io.BytesBuffer;
import haxe.io.Error;
import haxe.Timer;

/**
 * WebSocket transport implementation using sys.net.Socket.
 * Works on HashLink (hl), C++ (cpp), and Neko (neko) targets.
 *
 * Implements RFC 6455 WebSocket protocol with non-blocking I/O.
 * TLS is supported via sys.ssl.Socket when available on hl/cpp targets.
 * The transport is driven by the tick() method — call it every frame to
 * process I/O events, state transitions, and frame parsing.
 *
 * 基于 sys.net.Socket 的 WebSocket 传输实现。
 * 适用于 HashLink (hl)、C++ (cpp) 和 Neko (neko) 平台。
 *
 * 使用非阻塞 I/O 实现 RFC 6455 WebSocket 协议。
 * 在 hl/cpp 平台上，当 sys.ssl.Socket 可用时支持 TLS。
 * 传输层由 tick() 方法驱动 — 每帧调用以处理 I/O 事件、状态转换和帧解析。
 */
class SysWebSocketTransport implements RtTransportInterface {
    /** @inheritdoc */
    var connectCallback:RtConnectCallback;
    /** @inheritdoc */
    var disconnectCallback:RtDisconnectCallback;
    /** @inheritdoc */
    var errorCallback:RtTransportErrorCallback;
    /** @inheritdoc */
    var messageCallback:RtMessageCallback;

    /** Activity timeout in milliseconds. / 活动超时时间（毫秒）。 */
    var activityTimeout:Int;
    /** Transport type (Text or Binary). / 传输类型（文本或二进制）。 */
    var transportType:NRtTransportType;

    // State machine / 状态机
    /** Disconnected, idle. / 已断开连接，空闲状态。 */
    static inline var STATE_DISCONNECTED:Int = 0;
    /** TCP connecting in progress. / TCP 连接进行中。 */
    static inline var STATE_CONNECTING:Int = 1;
    /** WebSocket handshake in progress. / WebSocket 握手进行中。 */
    static inline var STATE_HANDSHAKING:Int = 2;
    /** Connected and ready. / 已连接，可正常通信。 */
    static inline var STATE_CONNECTED:Int = 3;
    /** Disconnecting, waiting for close handshake. / 正在断开，等待关闭握手完成。 */
    static inline var STATE_DISCONNECTING:Int = 4;
    /** Current state of the transport. / 传输层当前状态。 */
    var state:Int;

    // Socket / 套接字
    /** Underlying TCP socket. / 底层 TCP 套接字。 */
    var socket:Socket;
    /** Remote hostname. / 远程主机名。 */
    var host:String;
    /** Remote port. / 远程端口。 */
    var port:Int;
    /** Whether TLS/SSL is enabled. / 是否启用 TLS/SSL。 */
    var useSsl:Bool;
    /** WebSocket path extracted from URL. / 从 URL 中提取的 WebSocket 路径。 */
    var wsPath:String;
    /** Random WebSocket key for the opening handshake. / 用于握手阶段的随机 WebSocket 密钥。 */
    var wsKey:String;

    // Buffers / 缓冲区
    /** Outgoing data queue (frames to be sent). / 待发送的输出数据队列（帧数据）。 */
    var sendQueue:BytesBuffer;
    /** Incoming data buffer (data read from socket, not yet parsed). / 从套接字读取但尚未解析的输入数据缓冲区。 */
    var recvBuffer:BytesBuffer;
    /** Timestamp of the last I/O activity. / 上次 I/O 活动的时间戳。 */
    var lastActivity:Float;

    // Close handshake / 关闭握手
    /** Whether a close frame has been sent. / 是否已发送关闭帧。 */
    var closeSent:Bool;
    /** Whether a close frame has been received. / 是否已收到关闭帧。 */
    var closeReceived:Bool;
    /** Timestamp when the close handshake started. / 关闭握手开始的时间戳。 */
    var closeTimer:Float;

    /**
     * Constructor. Initializes default state, buffers, and timeout.
     * 构造函数。初始化默认状态、缓冲区和超时时间。
     */
    public function new() {
        activityTimeout = 30000;
        state = STATE_DISCONNECTED;
        sendQueue = new BytesBuffer();
        recvBuffer = new BytesBuffer();
        lastActivity = Timer.stamp();
        closeSent = false;
        closeReceived = false;
    }

    // ===== Callback setters =====
    // ===== 回调注册器 =====
    /** @inheritdoc */
    public function setConnectCallback(callback:RtConnectCallback):Void     { connectCallback = callback; }
    /** @inheritdoc */
    public function setDisconnectCallback(callback:RtDisconnectCallback):Void { disconnectCallback = callback; }
    /** @inheritdoc */
    public function setErrorCallback(callback:RtTransportErrorCallback):Void  { errorCallback = callback; }
    /** @inheritdoc */
    public function setMessageCallback(callback:RtMessageCallback):Void       { messageCallback = callback; }

    /** @inheritdoc */
    public function setActivityTimeout(timeoutMs:Int):Void { activityTimeout = timeoutMs; }
    /** @inheritdoc */
    public function getActivityTimeout():Int               { return activityTimeout; }

    /** @inheritdoc */
    public function isConnected():Bool    { return state == STATE_CONNECTED; }
    /** @inheritdoc */
    public function isConnecting():Bool   { return state == STATE_CONNECTING || state == STATE_HANDSHAKING; }

    // ===== Connect =====
    // ===== 连接 =====

    /**
     * Parse the WebSocket URL, resolve host/port/path, create a non-blocking socket,
     * and begin TCP connect. The handshake is sent once the socket becomes writable.
     *
     * 解析 WebSocket URL，解析主机/端口/路径，创建非阻塞套接字并开始 TCP 连接。
     * 当套接字变为可写状态后发送握手请求。
     */
    public function connect(url:String, type:NRtTransportType):Void {
        if (state != STATE_DISCONNECTED) {
            if (errorCallback != null) errorCallback("Already connected or connecting");
            return;
        }

        transportType = type;

        // Parse URL: ws[s]://host:port/path
        // 解析 URL：ws[s]://主机:端口/路径
        var remaining = url;
        useSsl = false;
        if (StringTools.startsWith(remaining, "wss://")) {
            useSsl = true;
            remaining = remaining.substr(6);
        } else if (StringTools.startsWith(remaining, "ws://")) {
            remaining = remaining.substr(5);
        }

        // Parse host:port/path
        // 解析主机:端口/路径
        var slashIdx = remaining.indexOf("/");
        var hostPort:String;
        if (slashIdx >= 0) {
            hostPort = remaining.substr(0, slashIdx);
            wsPath = remaining.substr(slashIdx);
        } else {
            hostPort = remaining;
            wsPath = "/";
        }

        // Parse host and port
        // 解析主机和端口
        var colonIdx = hostPort.indexOf(":");
        if (colonIdx >= 0) {
            host = hostPort.substr(0, colonIdx);
            port = Std.parseInt(hostPort.substr(colonIdx + 1));
        } else {
            host = hostPort;
            port = useSsl ? 443 : 7350;
        }

        // Generate WebSocket key
        // 生成 WebSocket 密钥
        wsKey = WebSocketFrame.generateWebSocketKey();

        // Create socket
        // 创建套接字
        try {
            #if (hl || cpp)
            if (useSsl) {
                try {
                    socket = new sys.ssl.Socket();
                } catch (e:Dynamic) {
                    if (errorCallback != null) errorCallback("SSL not available on this platform");
                    return;
                }
            } else {
                socket = new Socket();
            }
            #else
            socket = new Socket();
            #end
            socket.setBlocking(false);
            socket.connect(new Host(host), port);
        } catch (e:Dynamic) {
            if (errorCallback != null) errorCallback('Connect failed: $e');
            state = STATE_DISCONNECTED;
            return;
        }

        state = STATE_CONNECTING;
        lastActivity = Timer.stamp();
    }

    // ===== Disconnect =====
    // ===== 断开连接 =====

    /**
     * Initiate graceful disconnect by sending a close frame and waiting for the server's close frame.
     * 通过发送关闭帧并等待服务器的关闭帧来启动优雅断开。
     */
    public function disconnect():Void {
        if (state == STATE_DISCONNECTED || state == STATE_DISCONNECTING) return;

        // Send close frame if connected
        // 如果已连接则发送关闭帧
        if (state == STATE_CONNECTED) {
            var closeFrame = WebSocketFrame.createCloseFrame(1000, "");
            try {
                addToSendQueue(closeFrame);
            } catch (e:Dynamic) {}
            closeSent = true;
        }

        state = STATE_DISCONNECTING;
        closeTimer = Timer.stamp();
    }

    // ===== Send =====
    // ===== 发送 =====

    /**
     * Encode and enqueue a data frame. Returns false if not connected.
     * 编码并将数据帧加入发送队列。未连接时返回 false。
     */
    public function send(data:NBytes):Bool {
        if (state != STATE_CONNECTED) return false;

        try {
            var frame = (transportType == Binary)
                ? WebSocketFrame.createBinaryFrame(Bytes.ofString(data))
                : WebSocketFrame.createTextFrame(data);
            addToSendQueue(frame);
            return true;
        } catch (e:Dynamic) {
            return false;
        }
    }

    // ===== Tick =====
    // ===== 主循环 =====

    /**
     * Main tick method. Dispatches to the appropriate state handler.
     * Call once per frame to drive I/O and state transitions.
     *
     * 主循环方法。根据当前状态分派到对应的处理函数。
     * 每帧调用以驱动 I/O 和状态转换。
     */
    public function tick():Void {
        switch (state) {
            case STATE_CONNECTING:    tickConnecting();
            case STATE_HANDSHAKING:   tickHandshaking();
            case STATE_CONNECTED:     tickConnected();
            case STATE_DISCONNECTING: tickDisconnecting();
            default: // Nothing / 不做任何事
        }
    }

    // --- State: Waiting for TCP connect to complete ---
    // --- 状态：等待 TCP 连接完成 ---

    /**
     * Poll the socket for writability. When writable, TCP connect is done — send handshake.
     * 轮询套接字是否可写。可写时表示 TCP 连接已建立 — 发送握手请求。
     */
    function tickConnecting():Void {
        var readable = [socket];
        var writable = [socket];
        try {
            Socket.select(readable, writable, null, 0);
        } catch (e:Dynamic) {
            handleError('Connection failed: $e');
            return;
        }

        if (writable.length > 0) {
            // Socket is writable — connection established
            // 套接字可写 — 连接已建立
            doHandshake();
        } else if (Timer.stamp() - lastActivity > 10) {
            handleError("Connection timeout");
        }
    }

    // --- Send WebSocket handshake ---
    // --- 发送 WebSocket 握手 ---

    /**
     * Build and send the HTTP upgrade request to initiate the WebSocket handshake.
     * 构建并发送 HTTP 升级请求以启动 WebSocket 握手。
     */
    function doHandshake():Void {
        var sb = new StringBuf();
        sb.add('GET $wsPath HTTP/1.1\r\n');
        sb.add('Host: $host:$port\r\n');
        sb.add('Upgrade: websocket\r\n');
        sb.add('Connection: Upgrade\r\n');
        sb.add('Sec-WebSocket-Key: $wsKey\r\n');
        sb.add('Sec-WebSocket-Version: 13\r\n');
        sb.add('\r\n');

        try {
            var data = Bytes.ofString(sb.toString());
            socket.output.writeBytes(data, 0, data.length);
        } catch (e:haxe.io.Error) {
            if (e == haxe.io.Error.Blocked) {
                // Will retry in next tick
                // 将在下个 tick 重试
                return;
            }
            handleError('Handshake send failed: $e');
            return;
        } catch (e:Dynamic) {
            handleError('Handshake send failed: $e');
            return;
        }

        state = STATE_HANDSHAKING;
        recvBuffer = new BytesBuffer();
        lastActivity = Timer.stamp();
    }

    // --- State: Waiting for handshake response ---
    // --- 状态：等待握手响应 ---

    /**
     * Read data from the socket and attempt to parse the HTTP 101 response.
     * On success, transitions to STATE_CONNECTED and fires connectCallback.
     *
     * 从套接字读取数据并尝试解析 HTTP 101 响应。
     * 成功时切换到 STATE_CONNECTED 状态并触发 connectCallback。
     */
    function tickHandshaking():Void {
        if (Timer.stamp() - lastActivity > 10) {
            handleError("Handshake timeout");
            return;
        }

        readSocketToBuffer();
        var response = tryParseHandshakeResponse();
        if (response == "ok") {
            state = STATE_CONNECTED;
            lastActivity = Timer.stamp();
            if (connectCallback != null) connectCallback();
        } else if (response == "error") {
            handleError("Invalid handshake response");
        }
        // null = need more data, retry next tick
        // null = 需要更多数据，下个 tick 重试
    }

    /**
     * Attempt to parse a complete HTTP handshake response from the receive buffer.
     * Validates status 101, Upgrade header, and Sec-WebSocket-Accept.
     * Returns "ok", "error", or null (need more data).
     *
     * 尝试从接收缓冲区解析完整的 HTTP 握手响应。
     * 验证 101 状态码、Upgrade 头和 Sec-WebSocket-Accept 值。
     * 返回 "ok"、"error" 或 null（需要更多数据）。
     */
    function tryParseHandshakeResponse():String {
        var data = recvBuffer.getBytes();
        var str = data.toString();
        var endIdx = str.indexOf("\r\n\r\n");
        if (endIdx < 0) return null; // Need more data / 需要更多数据

        var header = str.substr(0, endIdx);

        // Check HTTP 101 / 检查 HTTP 101
        if (header.indexOf("101") < 0) return "error";

        // Check Upgrade header / 检查 Upgrade 头
        if (header.toLowerCase().indexOf("upgrade: websocket") < 0) return "error";

        // Validate Sec-WebSocket-Accept / 验证 Sec-WebSocket-Accept
        var expectedAccept = WebSocketFrame.computeAcceptKey(wsKey);
        var acceptIdx = header.toLowerCase().indexOf("sec-websocket-accept:");
        if (acceptIdx >= 0) {
            var acceptEnd = header.indexOf("\r\n", acceptIdx);
            var acceptLine = header.substr(acceptIdx, acceptEnd >= 0 ? acceptEnd - acceptIdx : header.length);
            var acceptValue = StringTools.trim(acceptLine.substr(acceptLine.indexOf(":") + 1));
            if (acceptValue != expectedAccept) return "error";
        } else {
            return "error";
        }

        // Remove header from buffer, keep any remaining post-header data
        // 从缓冲区移除头部，保留头部之后的剩余数据
        var remaining = str.substr(endIdx + 4);
        recvBuffer = new BytesBuffer();
        if (remaining.length > 0) {
            recvBuffer.addBytes(Bytes.ofString(remaining), 0, remaining.length);
        }

        return "ok";
    }

    // --- State: Connected, processing frames ---
    // --- 状态：已连接，处理帧 ---

    /**
     * Main connected-state handler. Reads from socket, parses incoming frames,
     * flushes the send queue, and sends periodic pings for keep-alive.
     *
     * 已连接状态的主处理函数。从套接字读取数据、解析传入帧、
     * 刷新发送队列，并定期发送 ping 以保持连接。
     */
    function tickConnected():Void {
        // Check activity timeout / 检查活动超时
        if (activityTimeout > 0 && Timer.stamp() - lastActivity > activityTimeout / 1000.0) {
            handleError("Activity timeout");
            return;
        }

        // Read from socket / 从套接字读取
        readSocketToBuffer();

        // Parse frames / 解析帧
        parseFrames();

        // Flush send queue / 刷新发送队列
        flushSendQueue();

        // Send ping every 30 seconds for keep-alive / 每 30 秒发送 ping 保持连接
        if (Timer.stamp() - lastActivity > 30) {
            var ping = WebSocketFrame.createPingFrame();
            addToSendQueue(ping);
        }
    }

    // --- State: Disconnecting ---
    // --- 状态：正在断开连接 ---

    /**
     * Flush remaining send data, wait for the server's close frame (or timeout),
     * then close the socket and fire disconnectCallback.
     *
     * 刷新剩余发送数据，等待服务器的关闭帧（或超时），
     * 然后关闭套接字并触发 disconnectCallback。
     */
    function tickDisconnecting():Void {
        // Flush send queue to send close frame
        // 刷新发送队列以发送关闭帧
        flushSendQueue();

        // Wait briefly for close frame from server
        // 短暂等待服务器的关闭帧
        readSocketToBuffer();
        parseFrames();

        // After timeout or close received, force close
        // 超时或收到关闭帧后强制关闭
        if (closeReceived || Timer.stamp() - closeTimer > 3.0) {
            var info:RtClientDisconnectInfo = {
                code: closeReceived ? DisconnectCode.NORMAL_CLOSURE : DisconnectCode.TRANSPORT_ERROR,
                reason: closeReceived ? "Normal closure" : "Close timeout",
                remote: closeReceived
            };
            closeSocketInternal();
            state = STATE_DISCONNECTED;
            closeSent = false;
            closeReceived = false;
            if (disconnectCallback != null) disconnectCallback(info);
        }
    }

    // ===== Internal helpers =====
    // ===== 内部辅助方法 =====

    /**
     * Read available data from the socket into the receive buffer.
     * Non-blocking — returns immediately if no data is available.
     *
     * 从套接字读取可用数据到接收缓冲区。
     * 非阻塞 — 无数据可用时立即返回。
     */
    function readSocketToBuffer():Void {
        try {
            var buf = Bytes.alloc(8192);
            var n = socket.input.readBytes(buf, 0, 8192);
            if (n > 0) {

                recvBuffer.addBytes(buf, 0, n);
                lastActivity = Timer.stamp();
            }
        } catch (e:haxe.io.Error) {
            if (e == haxe.io.Error.Blocked) return;
            handleError('Read error: $e');
        } catch (e:Dynamic) {
            handleError('Read error: $e');
        }
    }

    /**
     * Parse complete WebSocket frames from the receive buffer.
     * Calls handleFrame() for each complete frame.
     *
     * 从接收缓冲区解析完整的 WebSocket 帧。
     * 每个完整帧调用 handleFrame() 处理。
     */
    function parseFrames():Void {
        while (true) {
            var data = recvBuffer.getBytes();
            if (data.length < 2) break;

            var header = WebSocketFrame.decodeFrameHeader(data, 0);
            if (header == null) break;

            var totalLen = header.headerLen + header.payloadLen;
            if (data.length < totalLen) break; // Need more data / 需要更多数据


            // Extract payload / 提取载荷
            var rawPayload = data.sub(header.headerLen, header.payloadLen);
            var payload:Bytes;
            if (header.isMasked && header.maskKey != null) {
                payload = WebSocketFrame.unmask(rawPayload, header.maskKey, 0, header.payloadLen);
            } else {
                payload = rawPayload;
            }

            // Remove processed frame from buffer / 从缓冲区移除已处理的帧
            var remaining = data.length - totalLen;
            var newBuffer = new BytesBuffer();
            if (remaining > 0) {
                newBuffer.addBytes(data, totalLen, remaining);
            }
            recvBuffer = newBuffer;

            lastActivity = Timer.stamp();
            handleFrame(header.opcode, header.isFin, payload);
        }
    }

    /**
     * Dispatch a received frame based on its opcode.
     * Handles TEXT, BINARY, CLOSE, PING, PONG, and CONTINUATION opcodes.
     *
     * 根据操作码分派接收到的帧。
     * 处理 TEXT、BINARY、CLOSE、PING、PONG 和 CONTINUATION 操作码。
     */
    function handleFrame(opcode:Int, isFin:Bool, payload:Bytes):Void {
        switch (opcode) {
            case WebSocketFrame.OP_TEXT:
                var text = payload.toString();
                if (messageCallback != null) messageCallback(text);

            case WebSocketFrame.OP_BINARY:
                if (messageCallback != null) messageCallback(payload.toString());

            case WebSocketFrame.OP_CLOSE:
                closeReceived = true;
                var code = 1000;
                if (payload.length >= 2) {
                    code = (payload.get(0) << 8) | payload.get(1);
                }
                if (state == STATE_CONNECTED) {
                    // Echo close frame back / 回送关闭帧
                    var closeFrame = WebSocketFrame.createCloseFrame(code, "");
                    addToSendQueue(closeFrame);
                    closeSent = true;
                    state = STATE_DISCONNECTING;
                    closeTimer = Timer.stamp();
                }

            case WebSocketFrame.OP_PING:
                var pong = WebSocketFrame.createPongFrame(payload);
                addToSendQueue(pong);

            case WebSocketFrame.OP_PONG:
                // Pong received — just update activity / 收到 Pong — 仅更新活动时间
                // lastActivity already updated / lastActivity 已经更新

            case WebSocketFrame.OP_CONTINUATION:
                // For now, treat as data (full payload) / 暂时当作完整数据载荷处理
                if (messageCallback != null) messageCallback(payload.toString());
        }
    }

    /**
     * Write queued data to the socket. Handles partial writes (Blocked errors)
     * and keeps remaining data in the send queue for the next tick.
     *
     * 将队列数据写入套接字。处理部分写入（Blocked 错误），
     * 剩余数据保留在发送队列中等待下次 tick。
     */
    function flushSendQueue():Void {
        try {
            var allBytes = sendQueue.getBytes();
            if (allBytes.length == 0) return;

            var written = 0;
            try {
                socket.output.writeBytes(allBytes, 0, allBytes.length);
                written = allBytes.length;
            } catch (e:haxe.io.Error) {
                if (e == haxe.io.Error.Blocked) {
                    // Write what we can / 尽可能多地写入
                    var smallBuf = Bytes.alloc(Std.int(Math.min(allBytes.length, 4096)));
                    for (i in 0...smallBuf.length) smallBuf.set(i, allBytes.get(i));
                    socket.output.writeBytes(smallBuf, 0, smallBuf.length);
                    written = smallBuf.length;
                } else {
                    throw e;
                }
            }

            if (written > 0) {

                var remaining = allBytes.length - written;
                if (remaining > 0) {
                    var newQueue = new BytesBuffer();
                    newQueue.addBytes(allBytes, written, remaining);
                    sendQueue = newQueue;
                } else {
                    sendQueue = new BytesBuffer();
                }
            }
        } catch (e:Dynamic) {
            handleError('Write error: $e');
        }
    }

    /**
     * Append raw bytes to the send queue. Data will be flushed in the next tick().
     * 将原始字节追加到发送队列。数据将在下次 tick() 时刷新。
     */
    function addToSendQueue(data:Bytes):Void {
        sendQueue.addBytes(data, 0, data.length);
    }

    /**
     * Close the underlying socket and reset all buffers.
     * 关闭底层套接字并重置所有缓冲区。
     */
    function closeSocketInternal():Void {
        if (socket != null) {
            try {
                socket.close();
            } catch (e:Dynamic) {}
            socket = null;
        }
        sendQueue = new BytesBuffer();
        recvBuffer = new BytesBuffer();
    }

    /**
     * Handle a fatal error: close the socket, reset state, and fire error/disconnect callbacks.
     * 处理致命错误：关闭套接字、重置状态并触发错误/断开回调。
     */
    function handleError(message:String):Void {
        closeSocketInternal();
        state = STATE_DISCONNECTED;
        closeSent = false;
        closeReceived = false;
        if (errorCallback != null) errorCallback(message);

        // Also fire disconnect callback / 同时触发断开回调
        if (disconnectCallback != null) {
            var info:RtClientDisconnectInfo = {
                code: DisconnectCode.TRANSPORT_ERROR,
                reason: message,
                remote: false
            };
            disconnectCallback(info);
        }
    }
}

#end
