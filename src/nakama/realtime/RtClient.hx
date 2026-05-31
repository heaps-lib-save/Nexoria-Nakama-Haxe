package nakama.realtime;

import nakama.*;
import nakama.Types.NRtClientProtocol;
import nakama.Types.NRtTransportType;
import nakama.realtime.rtData.*;
import nakama.data.*;
import nakama.transport.*;
import haxe.Json;
import haxe.Timer;

/**
 * Default real-time client implementation for Nakama server.
 * Communicates over WebSocket using JSON protocol.
 */
class RtClient implements RtClientInterface {
    var transport:RtTransportInterface;
    var listener:RtClientListenerInterface;
    var userData:Dynamic;
    var host:String;
    var port:Int;
    var ssl:Bool;
    var session:SessionPtr;
    var heartbeatIntervalMs:Int;
    var lastHeartbeat:Float;
    var connected:Bool;
    var connecting:Bool;
    var nextCorrelationId:Int;
    var pendingCallbacks:Map<String, {success:Dynamic, error:RtErrorCallback}>;
    var messageQueue:Array<String>;

    public function new(host:String, port:Int, ssl:Bool, ?existingTransport:RtTransportPtr) {
        this.host = host;
        this.port = port;
        this.ssl = ssl;
        this.connected = false;
        this.connecting = false;
        this.nextCorrelationId = 1;
        this.heartbeatIntervalMs = 5000;
        this.messageQueue = [];
        this.pendingCallbacks = new Map<String, {success:Dynamic, error:RtErrorCallback}>();

        if (existingTransport != null) {
            transport = existingTransport;
        } else {
            transport = new WebSocketTransport();
        }

        transport.setConnectCallback(onTransportConnected);
        transport.setDisconnectCallback(onTransportDisconnected);
        transport.setErrorCallback(onTransportError);
        transport.setMessageCallback(onTransportMessage);
    }

    public function tick():Void {
        transport.tick();

        // Process queued messages
        while (messageQueue.length > 0) {
            var msg = messageQueue.shift();
            processMessage(msg);
        }

        // Send heartbeat
        if (connected) {
            var now = Timer.stamp();
            if (now - lastHeartbeat > heartbeatIntervalMs / 1000) {
                sendHeartbeat();
                lastHeartbeat = now;
            }
        }
    }

    public function getTransport():RtTransportPtr return transport;
    public function setListener(l:RtClientListenerInterface):Void { listener = l; }
    public function setUserData(data:Dynamic):Void { userData = data; }
    public function getUserData():Dynamic return userData;
    public function setHeartbeatIntervalMs(ms:Int):Void { heartbeatIntervalMs = ms; }
    public function getHeartbeatIntervalMs():Int return heartbeatIntervalMs;

    // ===== Connection =====
    public function connect(session:SessionPtr, createStatus:Bool, ?protocol:NRtClientProtocol):Void {
        this.session = session;
        connecting = true;

        var scheme = ssl ? "wss" : "ws";
        var actualPort = port == DEFAULT_PORT ? 7350 : port;
        var url = '$scheme://$host:$actualPort/ws?lang=en&status=${createStatus}&token=${session.getAuthToken()}';
        var transportType = protocol == Protobuf ? Binary : Text;

        transport.connect(url, transportType);
    }

    public function connectAsync(session:SessionPtr, createStatus:Bool, ?protocol:NRtClientProtocol):Promise<Unit> {
        var p = new Promise<Unit>();
        connect(session, createStatus, protocol);
        // The connection is async - we just start it and resolve when onConnect fires
        // Store the promise to resolve later
        var cid = "" + (nextCorrelationId++);
        pendingCallbacks[cid] = {success: function(v) p.resolve(v), error: function(e) p.reject({code: Unknown, message: "Connect failed"})};
        return p;
    }

    public function isConnecting():Bool return connecting;
    public function isConnected():Bool return connected;

    public function disconnect():Void {
        transport.disconnect();
    }

    public function disconnectAsync():Promise<Unit> {
        var p = new Promise<Unit>();
        disconnect();
        p.resolve(null);
        return p;
    }

    // ===== Chat =====
    public function joinChat(target:String, type:NChannelType, ?persistence:Bool, ?hidden:Bool, ?successCallback:NChannel->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("channel_join", {
            target: target,
            type: type.getIndex(),
            persistence: persistence,
            hidden: hidden
        }, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function leaveChat(channelId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("channel_leave", {channel_id: channelId}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function writeChatMessage(channelId:String, content:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("channel_message_send", {channel_id: channelId, content: content}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function updateChatMessage(channelId:String, messageId:String, content:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("channel_message_update", {channel_id: channelId, message_id: messageId, content: content}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function removeChatMessage(channelId:String, messageId:String, ?successCallback:NChannelMessageAck->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("channel_message_remove", {channel_id: channelId, message_id: messageId}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    // ===== Chat (async) =====
    public function joinChatAsync(target:String, type:NChannelType, ?persistence:Bool, ?hidden:Bool):Promise<NChannel> { var p = new Promise<NChannel>(); joinChat(target, type, persistence, hidden, function(c) p.resolve(c), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function leaveChatAsync(channelId:String):Promise<Unit> { var p = new Promise<Unit>(); leaveChat(channelId, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function writeChatMessageAsync(channelId:String, content:String):Promise<NChannelMessageAck> { var p = new Promise<NChannelMessageAck>(); writeChatMessage(channelId, content, function(a) p.resolve(a), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function updateChatMessageAsync(channelId:String, messageId:String, content:String):Promise<NChannelMessageAck> { var p = new Promise<NChannelMessageAck>(); updateChatMessage(channelId, messageId, content, function(a) p.resolve(a), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function removeChatMessageAsync(channelId:String, messageId:String):Promise<Unit> { var p = new Promise<Unit>(); removeChatMessage(channelId, messageId, function(a) p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }

    // ===== Matches =====
    public function createMatch(?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("match_create", {}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function joinMatch(matchId:String, metadata:NStringMap, ?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("match_join", {match_id: matchId, metadata: metadata}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function joinMatchByToken(token:String, ?successCallback:NMatch->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("match_join", {token: token}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function leaveMatch(matchId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("match_leave", {match_id: matchId}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function sendMatchData(matchId:String, opCode:haxe.Int64, data:NBytes, ?presences:Array<UserPresence>):Void {
        var encoded = haxe.crypto.Base64.encode(haxe.io.Bytes.ofString(data));
        var msg:Dynamic = {match_id: matchId, op_code: Std.parseInt(Std.string(opCode)), data: encoded};
        if (presences != null && presences.length > 0) {
            msg.presences = presences;
        }
        sendMessage("match_data_send", msg, null, null);
    }

    public function createMatchAsync():Promise<NMatch> { var p = new Promise<NMatch>(); createMatch(function(m) p.resolve(m), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function joinMatchAsync(matchId:String, metadata:NStringMap):Promise<NMatch> { var p = new Promise<NMatch>(); joinMatch(matchId, metadata, function(m) p.resolve(m), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function joinMatchByTokenAsync(token:String):Promise<NMatch> { var p = new Promise<NMatch>(); joinMatchByToken(token, function(m) p.resolve(m), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function leaveMatchAsync(matchId:String):Promise<Unit> { var p = new Promise<Unit>(); leaveMatch(matchId, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function sendMatchDataAsync(matchId:String, opCode:haxe.Int64, data:NBytes, ?presences:Array<UserPresence>):Promise<Unit> { var p = new Promise<Unit>(); sendMatchData(matchId, opCode, data, presences); p.resolve(null); return p; }

    // ===== Matchmaker =====
    public function addMatchmaker(?minCount:Int, ?maxCount:Int, ?query:String, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int, ?successCallback:NMatchmakerTicket->Void, ?errorCallback:RtErrorCallback):Void {
        var msg:Dynamic = {};
        if (minCount != null) msg.min_count = minCount;
        if (maxCount != null) msg.max_count = maxCount;
        if (query != null) msg.query = query;
        if (stringProperties != null && stringProperties.keys().hasNext()) msg.string_properties = stringProperties;
        if (numericProperties != null && numericProperties.keys().hasNext()) msg.numeric_properties = numericProperties;
        if (countMultiple != null) msg.count_multiple = countMultiple;
        sendMessage("matchmaker_add", msg, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function removeMatchmaker(ticket:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("matchmaker_remove", {ticket: ticket}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function addMatchmakerAsync(?minCount:Int, ?maxCount:Int, ?query:String, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int):Promise<NMatchmakerTicket> { var p = new Promise<NMatchmakerTicket>(); addMatchmaker(minCount, maxCount, query, stringProperties, numericProperties, countMultiple, function(t) p.resolve(t), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function removeMatchmakerAsync(ticket:String):Promise<Unit> { var p = new Promise<Unit>(); removeMatchmaker(ticket, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }

    // ===== Status =====
    public function followUsers(userIds:Array<String>, ?successCallback:NStatus->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("status_follow", {user_ids: userIds}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function unfollowUsers(userIds:Array<String>, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("status_unfollow", {user_ids: userIds}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function updateStatus(status:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("status_update", {status: status}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function followUsersAsync(userIds:Array<String>):Promise<NStatus> { var p = new Promise<NStatus>(); followUsers(userIds, function(s) p.resolve(s), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function unfollowUsersAsync(userIds:Array<String>):Promise<Unit> { var p = new Promise<Unit>(); unfollowUsers(userIds, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function updateStatusAsync(status:String):Promise<Unit> { var p = new Promise<Unit>(); updateStatus(status, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }

    // ===== RPC =====
    public function rpc(id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("rpc", {id: id, payload: payload}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function rpcAsync(id:String, ?payload:String):Promise<NRpc> { var p = new Promise<NRpc>(); rpc(id, payload, function(r) p.resolve(r), function(e) p.reject({code: Unknown, message: e.message})); return p; }

    // ===== Parties =====
    public function acceptPartyMember(partyId:String, presence:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_accept", {party_id: partyId, presence: presence}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function addMatchmakerParty(partyId:String, query:String, minCount:Int, maxCount:Int, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int, ?successCallback:NPartyMatchmakerTicket->Void, ?errorCallback:RtErrorCallback):Void {
        var msg:Dynamic = {party_id: partyId, query: query, min_count: minCount, max_count: maxCount};
        if (stringProperties != null && stringProperties.keys().hasNext()) msg.string_properties = stringProperties;
        if (numericProperties != null && numericProperties.keys().hasNext()) msg.numeric_properties = numericProperties;
        if (countMultiple != null) msg.count_multiple = countMultiple;
        sendMessage("party_matchmaker_add", msg, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function closeParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_close", {party_id: partyId}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function createParty(open:Bool, maxSize:Int, ?successCallback:NParty->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_create", {open: open, max_size: maxSize}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function joinParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_join", {party_id: partyId}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function leaveParty(partyId:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_leave", {party_id: partyId}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function listPartyJoinRequests(partyId:String, ?successCallback:NPartyJoinRequest->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_join_request_list", {party_id: partyId}, function(data:Dynamic) {
            if (successCallback != null) successCallback(data);
        }, errorCallback);
    }

    public function promotePartyMember(partyId:String, partyMember:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_promote", {party_id: partyId, presence: partyMember}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function removeMatchmakerParty(partyId:String, ticket:String, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_matchmaker_remove", {party_id: partyId, ticket: ticket}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function removePartyMember(partyId:String, presence:UserPresence, ?successCallback:Void->Void, ?errorCallback:RtErrorCallback):Void {
        sendMessage("party_remove", {party_id: partyId, presence: presence}, function(data:Dynamic) {
            if (successCallback != null) successCallback();
        }, errorCallback);
    }

    public function sendPartyData(partyId:String, opCode:haxe.Int64, data:NBytes):Void {
        sendMessage("party_data_send", {party_id: partyId, op_code: Std.parseInt(Std.string(opCode)), data: haxe.crypto.Base64.encode(haxe.io.Bytes.ofString(data))}, null, null);
    }

    // ===== Party (async) =====
    public function acceptPartyMemberAsync(partyId:String, presence:UserPresence):Promise<Unit> { var p = new Promise<Unit>(); acceptPartyMember(partyId, presence, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function addMatchmakerPartyAsync(partyId:String, query:String, minCount:Int, maxCount:Int, ?stringProperties:NStringMap, ?numericProperties:NStringDoubleMap, ?countMultiple:Int):Promise<NPartyMatchmakerTicket> { var p = new Promise<NPartyMatchmakerTicket>(); addMatchmakerParty(partyId, query, minCount, maxCount, stringProperties, numericProperties, countMultiple, function(t) p.resolve(t), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function closePartyAsync(partyId:String):Promise<Unit> { var p = new Promise<Unit>(); closeParty(partyId, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function createPartyAsync(open:Bool, maxSize:Int):Promise<NParty> { var p = new Promise<NParty>(); createParty(open, maxSize, function(party) p.resolve(party), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function joinPartyAsync(partyId:String):Promise<Unit> { var p = new Promise<Unit>(); joinParty(partyId, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function leavePartyAsync(partyId:String):Promise<Unit> { var p = new Promise<Unit>(); leaveParty(partyId, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function listPartyJoinRequestsAsync(partyId:String):Promise<NPartyJoinRequest> { var p = new Promise<NPartyJoinRequest>(); listPartyJoinRequests(partyId, function(r) p.resolve(r), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function promotePartyMemberAsync(partyId:String, partyMember:UserPresence):Promise<Unit> { var p = new Promise<Unit>(); promotePartyMember(partyId, partyMember, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function removeMatchmakerPartyAsync(partyId:String, ticket:String):Promise<Unit> { var p = new Promise<Unit>(); removeMatchmakerParty(partyId, ticket, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function removePartyMemberAsync(partyId:String, presence:UserPresence):Promise<Unit> { var p = new Promise<Unit>(); removePartyMember(partyId, presence, function() p.resolve(null), function(e) p.reject({code: Unknown, message: e.message})); return p; }
    public function sendPartyDataAsync(partyId:String, opCode:haxe.Int64, data:NBytes):Promise<Unit> { var p = new Promise<Unit>(); sendPartyData(partyId, opCode, data); p.resolve(null); return p; }

    // ===== Internal methods =====
    function sendMessage(type:String, body:Dynamic, ?success:Dynamic->Void, ?error:RtErrorCallback):Void {
        var cid = "" + (nextCorrelationId++);
        var msg:Dynamic = {cid: cid};
        Reflect.setField(msg, type, body);
        var json = haxe.Json.stringify(msg);
        if (success != null || error != null) {
            pendingCallbacks[cid] = {success: success, error: error};
        }
        transport.send(json);
    }

    function sendHeartbeat():Void {
        // WebSocket-level ping/pong is handled by the transport layer.
        // No need to send JSON heartbeat messages that the server rejects.
    }

    function processMessage(json:String):Void {
        try {
            var msg:Dynamic = haxe.Json.parse(json);

            // Check if it's a server-initiated event (no cid)
            var hasCid = Reflect.hasField(msg, "cid");
            var msgCid:String = hasCid ? Reflect.field(msg, "cid") : null;

            if (!hasCid || msgCid == null || msgCid == "") {
                dispatchEvent(msg);
                return;
            }

            // Check for error
            if (Reflect.hasField(msg, "error")) {
                var errData:Dynamic = Reflect.field(msg, "error");
                var rtError:NRtError = {
                    code: UNKNOWN,
                    message: Reflect.hasField(errData, "message") ? Reflect.field(errData, "message") : "Unknown error",
                    context: []
                };
                var cb = pendingCallbacks[msgCid];
                if (cb != null && cb.error != null) {
                    cb.error(rtError);
                    pendingCallbacks.remove(msgCid);
                }
                return;
            }

            // Find the data field (the key that's not "cid" or "error")
            var data:Dynamic = null;
            for (field in Reflect.fields(msg)) {
                if (field != "cid" && field != "error") {
                    data = Reflect.field(msg, field);
                    break;
                }
            }

            var cb = pendingCallbacks[msgCid];
            if (cb != null && cb.success != null) {
                cb.success(data);
                pendingCallbacks.remove(msgCid);
            }
        } catch (e:Dynamic) {
            // Failed to parse message
        }
    }

    function dispatchEvent(msg:Dynamic):Void {
        if (listener == null) return;

        // Server events have the event type as a key on the root object, e.g. {"channel_message": {...}}
        // Find the first field that isn't a metadata key
        var eventType:String = "";
        var body:Dynamic = null;
        for (field in Reflect.fields(msg)) {
            if (field != "cid") {
                eventType = field;
                body = Reflect.field(msg, field);
                break;
            }
        }

        switch (eventType) {
            case "channel_message": listener.onChannelMessage(cast body);
            case "channel_presence_event": listener.onChannelPresence(cast body);
            case "match_data": listener.onMatchData(cast body);
            case "match_presence_event": listener.onMatchPresence(cast body);
            case "matchmaker_matched": listener.onMatchmakerMatched(cast body);
            case "notifications": listener.onNotifications(cast body);
            case "status_presence_event": listener.onStatusPresence(cast body);
            case "stream_presence_event": listener.onStreamPresence(cast body);
            case "stream_data": listener.onStreamData(cast body);
            case "party": listener.onParty(cast body);
            case "party_close": listener.onPartyClosed(cast body);
            case "party_data": listener.onPartyData(cast body);
            case "party_join_request": listener.onPartyJoinRequest(cast body);
            case "party_leader": listener.onPartyLeader(cast body);
            case "party_matchmaker_ticket": listener.onPartyMatchmakerTicket(cast body);
            case "party_presence_event": listener.onPartyPresence(cast body);
            case "error": listener.onError(cast body);
            default: // Unknown event
        }
    }

    function onTransportConnected():Void {
        connected = true;
        connecting = false;
        lastHeartbeat = Timer.stamp();
        if (listener != null) listener.onConnect();
    }

    function onTransportDisconnected(info:RtClientDisconnectInfo):Void {
        connected = false;
        connecting = false;
        if (listener != null) listener.onDisconnect(info);
    }

    function onTransportError(error:String):Void {
        if (listener != null) {
            var rtError:NRtError = {code: CONNECT_ERROR, message: error, context: new Map<String, String>()};
            listener.onError(rtError);
        }
    }

    function onTransportMessage(data:NBytes):Void {
        messageQueue.push(data);
    }
}
