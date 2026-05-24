package nakama.realtime;

import nakama.*;
import nakama.Types.NRtClientProtocol;
import nakama.realtime.rtData.*;
import nakama.data.*;
import nakama.transport.*;
import nakama.Unit;

/**
 * Error callback type for real-time operations.
 * 实时操作的错误回调类型。
 */
typedef RtErrorCallback = NRtError->Void;

/**
 * Real-time client interface for WebSocket communication with Nakama server.
 * Provides callback and Promise-based async variants for every operation.
 *
 * Nakama 服务端 WebSocket 实时通信客户端接口。
 * 每个操作都提供 callback 和 Promise 两种异步方式。
 */
interface RtClientInterface {
    // ===== Configuration / 配置 =====

    /** Process pending messages. Call this every frame. / 处理待处理消息。每帧调用。 */
    function tick():Void;
    /** Get the underlying transport. / 获取底层传输层。 */
    function getTransport():RtTransportPtr;
    /** Set the event listener. / 设置事件监听器。 */
    function setListener(listener:RtClientListenerInterface):Void;
    /** Attach arbitrary user data. / 附加自定义用户数据。 */
    function setUserData(userData:Dynamic):Void;
    /** Get attached user data. / 获取附加的用户数据。 */
    function getUserData():Dynamic;
    /** Set heartbeat interval in milliseconds. / 设置心跳间隔（毫秒）。 */
    function setHeartbeatIntervalMs(ms:Int):Void;
    /** Get the current heartbeat interval. / 获取当前心跳间隔。 */
    function getHeartbeatIntervalMs():Int;

    // ===== Connection / 连接 =====

    /** Connect to the server with a session. / 使用会话连接到服务器。 */
    function connect(session:SessionPtr, createStatus:Bool, ?protocol:NRtClientProtocol):Void;
    /** Connect to the server (Promise). / 连接到服务器 (Promise)。 */
    function connectAsync(session:SessionPtr, createStatus:Bool, ?protocol:NRtClientProtocol):Promise<Unit>;
    /** Whether a connection is in progress. / 是否正在连接中。 */
    function isConnecting():Bool;
    /** Whether the client is currently connected. / 是否已连接。 */
    function isConnected():Bool;
    /** Disconnect from the server. / 断开与服务器的连接。 */
    function disconnect():Void;
    /** Disconnect from the server (Promise). / 断开连接 (Promise)。 */
    function disconnectAsync():Promise<Unit>;

    // ===== Chat / 聊天 =====

    /** Join a chat channel by name/type. / 按名称/类型加入聊天频道。 */
    function joinChat(target:String, type:NChannelType, ?persistence:Bool, ?hidden:Bool, ?successCallback:NChannel->Void, ?errorCallback:RtErrorCallback):Void;
    /** Leave a chat channel. / 离开聊天频道。 */
    function leaveChat(channelId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Send a message to a chat channel. Content must be valid JSON. / 向聊天频道发送消息。content 必须是有效 JSON。 */
    function writeChatMessage(channelId:String, content:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void;
    /** Update an existing chat message. / 更新已有聊天消息。 */
    function updateChatMessage(channelId:String, messageId:String, content:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void;
    /** Remove a chat message. / 删除聊天消息。 */
    function removeChatMessage(channelId:String, messageId:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void;

    // Async chat variants / 异步聊天方法
    function joinChatAsync(target:String, type:NChannelType, ?persistence:Bool, ?hidden:Bool):Promise<NChannel>;
    function leaveChatAsync(channelId:String):Promise<Unit>;
    function writeChatMessageAsync(channelId:String, content:String):Promise<NChannelMessageAck>;
    function updateChatMessageAsync(channelId:String, messageId:String, content:String):Promise<NChannelMessageAck>;
    function removeChatMessageAsync(channelId:String, messageId:String):Promise<Unit>;

    // ===== Matches / 比赛 =====

    /** Create a new authoritative match on the server. / 在服务器上创建新的权威比赛。 */
    function createMatch(?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void;
    /** Join an existing match by ID. / 按 ID 加入已有比赛。 */
    function joinMatch(matchId:String, metadata:NStringMap, ?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void;
    /** Join a match using a match token. / 使用比赛 token 加入比赛。 */
    function joinMatchByToken(token:String, ?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void;
    /** Leave a match. / 离开比赛。 */
    function leaveMatch(matchId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Send binary data to a match. / 向比赛发送二进制数据。 */
    function sendMatchData(matchId:String, opCode:haxe.Int64, data:NBytes, ?presences:Array<UserPresence>):Void;

    // Async match variants / 异步比赛方法
    function createMatchAsync():Promise<NMatch>;
    function joinMatchAsync(matchId:String, metadata:NStringMap):Promise<NMatch>;
    function joinMatchByTokenAsync(token:String):Promise<NMatch>;
    function leaveMatchAsync(matchId:String):Promise<Unit>;
    function sendMatchDataAsync(matchId:String, opCode:haxe.Int64, data:NBytes, ?presences:Array<UserPresence>):Promise<Unit>;

    // ===== Matchmaker / 匹配器 =====

    /** Enter the matchmaking queue. / 进入匹配队列。 */
    function addMatchmaker(?minCount:Int, ?maxCount:Int, ?query:String, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int, ?successCallback:NMatchmakerTicket->Void, ?errorCallback:RtErrorCallback):Void;
    /** Leave the matchmaking queue by ticket. / 通过票据离开匹配队列。 */
    function removeMatchmaker(ticket:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;

    // Async matchmaker variants / 异步匹配器方法
    function addMatchmakerAsync(?minCount:Int, ?maxCount:Int, ?query:String, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int):Promise<NMatchmakerTicket>;
    function removeMatchmakerAsync(ticket:String):Promise<Unit>;

    // ===== Status / 状态 =====

    /** Follow users to receive their status updates. / 关注用户以接收状态更新。 */
    function followUsers(userIds:Array<String>, ?successCallback:NStatus->Void, ?errorCallback:RtErrorCallback):Void;
    /** Unfollow users. / 取消关注用户。 */
    function unfollowUsers(userIds:Array<String>, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Update the current user's online status. / 更新当前用户的在线状态。 */
    function updateStatus(status:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;

    // Async status variants / 异步状态方法
    function followUsersAsync(userIds:Array<String>):Promise<NStatus>;
    function unfollowUsersAsync(userIds:Array<String>):Promise<Unit>;
    function updateStatusAsync(status:String):Promise<Unit>;

    // ===== RPC / 远程过程调用 =====

    /** Call a server-side RPC function over the socket. / 通过 Socket 调用服务端 RPC 函数。 */
    function rpc(id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:RtErrorCallback):Void;
    function rpcAsync(id:String, ?payload:String):Promise<NRpc>;

    // ===== Parties / 组队 =====

    /** Accept a join request from a party member. / 接受组队成员的加入请求。 */
    function acceptPartyMember(partyId:String, presence:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Add the party to the matchmaker queue. / 将组队加入匹配队列。 */
    function addMatchmakerParty(partyId:String, query:String, minCount:Int, maxCount:Int, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int, ?successCallback:NPartyMatchmakerTicket->Void, ?errorCallback:RtErrorCallback):Void;
    /** Close a party. / 关闭组队。 */
    function closeParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Create a new party. / 创建新组队。 */
    function createParty(open:Bool, maxSize:Int, ?successCallback:NParty->Void, ?errorCallback:RtErrorCallback):Void;
    /** Join an existing party. / 加入已有组队。 */
    function joinParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Leave a party. / 离开组队。 */
    function leaveParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** List pending join requests for a party. / 列出组队的待处理加入请求。 */
    function listPartyJoinRequests(partyId:String, ?successCallback:NPartyJoinRequest->Void, ?errorCallback:RtErrorCallback):Void;
    /** Promote a party member to leader. / 提升组队成员为队长。 */
    function promotePartyMember(partyId:String, partyMember:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Remove the party from matchmaker queue. / 将组队移出匹配队列。 */
    function removeMatchmakerParty(partyId:String, ticket:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Remove a member from a party. / 从组队中移除成员。 */
    function removePartyMember(partyId:String, presence:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void;
    /** Send binary data to a party. / 向组队发送二进制数据。 */
    function sendPartyData(partyId:String, opCode:haxe.Int64, data:NBytes):Void;

    // Async party variants / 异步组队方法
    function acceptPartyMemberAsync(partyId:String, presence:UserPresence):Promise<Unit>;
    function addMatchmakerPartyAsync(partyId:String, query:String, minCount:Int, maxCount:Int, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int):Promise<NPartyMatchmakerTicket>;
    function closePartyAsync(partyId:String):Promise<Unit>;
    function createPartyAsync(open:Bool, maxSize:Int):Promise<NParty>;
    function joinPartyAsync(partyId:String):Promise<Unit>;
    function leavePartyAsync(partyId:String):Promise<Unit>;
    function listPartyJoinRequestsAsync(partyId:String):Promise<NPartyJoinRequest>;
    function promotePartyMemberAsync(partyId:String, partyMember:UserPresence):Promise<Unit>;
    function removeMatchmakerPartyAsync(partyId:String, ticket:String):Promise<Unit>;
    function removePartyMemberAsync(partyId:String, presence:UserPresence):Promise<Unit>;
    function sendPartyDataAsync(partyId:String, opCode:haxe.Int64, data:NBytes):Promise<Unit>;
}

typedef RtClientPtr = RtClientInterface;
