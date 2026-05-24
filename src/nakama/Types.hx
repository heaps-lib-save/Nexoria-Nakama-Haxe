package nakama;

/**
 * Core types and enums for the Nakama SDK.
 * Nakama SDK 核心类型与枚举。
 */

/** UNIX timestamp in milliseconds. Use Utils.getUnixTimestampMs() for current time. / UNIX 毫秒时间戳。使用 Utils.getUnixTimestampMs() 获取当前时间。 */
typedef NTimestamp = haxe.Int64;

/** Array of bytes represented as a string. / 以字符串表示的字节数组。 */
typedef NBytes = String;

/** Map of string key-value pairs. / 字符串键值对映射。 */
typedef NStringMap = Map<String, String>;

/** Map of string-to-float pairs. / 字符串到浮点数的映射。 */
typedef NStringDoubleMap = Map<String, Float>;

/** Default port constant. The actual port will be selected automatically. / 默认端口常量。实际端口会自动选择。 */
extern inline var DEFAULT_PORT:Int = -1;

/** Group membership role. / 群组成员角色。 */
enum NUserGroupState {
    /** User has full control of the group. / 超级管理员，拥有群组完全控制权。 */
    SUPERADMIN;
    /** User has elevated privileges. / 管理员，拥有额外权限。 */
    ADMIN;
    /** Regular group member. / 普通成员。 */
    MEMBER;
    /** User has requested to join. / 用户已请求加入。 */
    JOIN_REQUEST;
}

/** Chat channel types available on the server. / 服务器上可用的聊天频道类型。 */
enum NChannelType {
    /** Default type, treated as ROOM. / 默认类型，视为房间。 */
    TYPE_UNSPECIFIED;
    /** Dynamic chat room created by name. / 按名称动态创建的聊天房间。 */
    ROOM;
    /** Private 1-on-1 chat. / 两人私聊。 */
    DIRECT_MESSAGE;
    /** Chat within a group. / 群组内聊天。 */
    GROUP;
}

/** Error codes for REST API responses. / REST API 响应错误码。 */
enum ErrorCode {
    /** Unknown error. / 未知错误。 */
    Unknown;
    /** Requested entity was not found. / 请求的实体未找到。 */
    NotFound;
    /** Entity already exists. / 实体已存在。 */
    AlreadyExists;
    /** Invalid argument specified. / 客户端指定了无效参数。 */
    InvalidArgument;
    /** Missing or invalid authentication. / 缺少或无效的认证凭据。 */
    Unauthenticated;
    /** Caller lacks permission. / 调用者没有执行此操作的权限。 */
    PermissionDenied;
    /** Service is temporarily unavailable. / 服务暂时不可用（瞬时故障）。 */
    ConnectionError;
    /** Internal server error. / 内部服务器错误。 */
    InternalError;
    /** Request was cancelled by the user. / 请求已被用户取消。 */
    CancelledByUser;
}

/** Friendship state. / 好友状态。 */
enum NFriendState {
    /** User is a confirmed friend. / 已确认的好友。 */
    Friend;
    /** An invite has been sent. / 已发送好友邀请。 */
    InviteSent;
    /** An invite has been received. / 已收到好友邀请。 */
    InviteReceived;
    /** User is blocked. / 用户已被屏蔽。 */
    Blocked;
}

/** Communication protocol for the real-time socket. / 实时 Socket 通信协议。 */
enum NRtClientProtocol {
    /** Protobuf binary protocol (production recommended). / Protobuf 二进制协议（生产环境推荐）。 */
    Protobuf;
    /** JSON text protocol (useful for debugging). / JSON 文本协议（便于调试）。 */
    Json;
}

/** Transport framing type for real-time communication. / 实时通信的传输帧类型。 */
enum NRtTransportType {
    /** Binary frames (Protobuf). / 二进制帧（Protobuf 协议）。 */
    Binary;
    /** Text frames (JSON). / 文本帧（JSON 协议）。 */
    Text;
}

/** HTTP request method. / HTTP 请求方法。 */
enum NHttpReqMethod {
    GET;
    POST;
    PUT;
    /** DELETE (named DEL to avoid Haxe keyword conflict). / DELETE（命名为 DEL 以避免 Haxe 关键字冲突）。 */
    DEL;
}

/** Read permission for storage objects. / 存储对象的读取权限。 */
enum NStoragePermissionRead {
    /** No read access. / 无读取权限。 */
    NO_READ;
    /** Only the owner can read. / 仅拥有者可读。 */
    OWNER_READ;
    /** Anyone can read. / 公开可读。 */
    PUBLIC_READ;
}

/** Write permission for storage objects. / 存储对象的写入权限。 */
enum NStoragePermissionWrite {
    /** No write access. / 无写入权限。 */
    NO_WRITE;
    /** Only the owner can write. / 仅拥有者可写。 */
    OWNER_WRITE;
}
