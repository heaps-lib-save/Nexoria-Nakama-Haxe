package nakama.transport;

import nakama.Types.NBytes;
import nakama.Types.NRtTransportType;
import nakama.realtime.RtClientDisconnectInfo;

/**
 * Connect callback type. Called when the real-time connection is established.
 * 连接成功回调类型。实时连接建立后调用。
 */
typedef RtConnectCallback = Void->Void;

/**
 * Disconnect callback type. Called when the real-time connection is closed.
 * Receives a RtClientDisconnectInfo with reason and code.
 *
 * 断开连接回调类型。实时连接关闭后调用。
 * 接收 RtClientDisconnectInfo 对象，其中包含断开原因和状态码。
 */
typedef RtDisconnectCallback = RtClientDisconnectInfo->Void;

/**
 * Error callback type for transport-level errors.
 * Receives a human-readable error message string.
 *
 * 传输错误回调类型。
 * 接收一个可读的错误消息字符串。
 */
typedef RtTransportErrorCallback = String->Void;

/**
 * Message callback type for incoming real-time data.
 * Receives raw bytes from the server.
 *
 * 接收实时数据的消息回调类型。
 * 接收来自服务器的原始字节数据。
 */
typedef RtMessageCallback = NBytes->Void;

/**
 * A real-time transport interface to send and receive data over WebSocket.
 * Provides callback registration, lifecycle management (connect/disconnect/tick),
 * and status query methods.
 *
 * 实时传输接口，用于通过 WebSocket 发送和接收数据。
 * 提供回调注册、生命周期管理（connect/disconnect/tick）以及状态查询方法。
 */
interface RtTransportInterface {
    /** Register the callback invoked when the connection opens successfully. / 注册连接成功时调用的回调。 */
    function setConnectCallback(callback:RtConnectCallback):Void;
    /** Register the callback invoked when the connection is closed. / 注册连接关闭时调用的回调。 */
    function setDisconnectCallback(callback:RtDisconnectCallback):Void;
    /** Register the callback invoked on transport errors. / 注册传输错误时调用的回调。 */
    function setErrorCallback(callback:RtTransportErrorCallback):Void;
    /** Register the callback invoked when a message is received. / 注册接收到消息时调用的回调。 */
    function setMessageCallback(callback:RtMessageCallback):Void;

    /** Set the activity timeout in milliseconds. 0 disables timeout. / 设置活动超时时间（毫秒）。0 表示禁用。 */
    function setActivityTimeout(timeoutMs:Int):Void;
    /** Get the current activity timeout in milliseconds. / 获取当前活动超时时间（毫秒）。 */
    function getActivityTimeout():Int;

    /** Process pending I/O and state transitions. Call each frame. / 处理待处理的 I/O 和状态转换。每帧调用。 */
    function tick():Void;
    /** Initiate a connection to the given WebSocket URL with the specified transport type. / 使用指定的传输类型连接到给定的 WebSocket URL。 */
    function connect(url:String, type:NRtTransportType):Void;
    /** Disconnect from the server and clean up resources. / 断开与服务器的连接并清理资源。 */
    function disconnect():Void;

    /** Returns true if the transport is currently connected. / 如果传输层当前已连接则返回 true。 */
    function isConnected():Bool;
    /** Returns true if a connection attempt is in progress. / 如果正在进行连接尝试则返回 true。 */
    function isConnecting():Bool;

    /** Send data to the server. Returns true on success. / 向服务器发送数据。成功返回 true。 */
    function send(data:NBytes):Bool;
}

/**
 * Pointer / reference type for the real-time transport interface.
 * 实时传输接口的指针/引用类型。
 */
typedef RtTransportPtr = RtTransportInterface;
