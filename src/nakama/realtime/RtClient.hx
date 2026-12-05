package nakama.realtime;

import nakama.*;
import nakama.Types.NRtClientProtocol;
import nakama.Types.NRtTransportType;
import nakama.realtime.rtData.*;
import nakama.data.*;
import nakama.transport.*;
import haxe.Json;
import haxe.Timer;

private enum ConnectionState {
    Idle;
    Connecting;
    Connected;
    Disconnecting;
}

private typedef PendingRequest = {
    var success:Dynamic->Void;
    var error:RtErrorCallback;
}

/**
 * Default real-time client implementation for Nakama server.
 * Communicates over WebSocket using JSON protocol.
 */
class RtClient implements RtClientInterface {
    static inline var CLOSE_ERROR = "Realtime connection could not be closed";

    var transport:RtTransportInterface;
    var listener:RtClientListenerInterface;
    var userData:Dynamic;
    var host:String;
    var port:Int;
    var ssl:Bool;
    var heartbeatIntervalMs:Int;
    var lastHeartbeat:Float;
    var state:ConnectionState = Idle;
    var generation:Int = 0;
    var awaitingDisconnect:Bool = false;
    var pendingConnect:Promise<Unit>;
    var nextCorrelationId:Int;
    var pendingCallbacks:Map<String, PendingRequest>;
    var messageQueue:Array<String>;
    var transportDepth:Int = 0;
    var transportEvents:Array<Void->Void> = [];

    public function new(host:String, port:Int, ssl:Bool, ?existingTransport:RtTransportPtr) {
        this.host = host;
        this.port = port;
        this.ssl = ssl;
        this.nextCorrelationId = 1;
        this.heartbeatIntervalMs = 5000;
        this.messageQueue = [];
        this.pendingCallbacks = new Map<String, PendingRequest>();

        if (existingTransport != null) {
            transport = existingTransport;
        } else {
            transport = new WebSocketTransport();
        }

        bindTransportCallbacks();
    }

    public function tick():Void {
        var activeGeneration = generation;
        if (!runTransport(transport.tick) && generation == activeGeneration) {
            onTransportError("Realtime transport failed while processing events");
        }

        activeGeneration = generation;
        while (generation == activeGeneration && messageQueue.length > 0) {
            processMessage(messageQueue.shift(), pendingCallbacks, listener);
        }

        // Send heartbeat
        if (state == Connected) {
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
        startConnection(session, createStatus, protocol, null);
    }

    public function connectAsync(session:SessionPtr, createStatus:Bool, ?protocol:NRtClientProtocol):Promise<Unit> {
        var promise = new Promise<Unit>();
        startConnection(session, createStatus, protocol, promise);
        return promise;
    }

    function startConnection(session:SessionPtr, createStatus:Bool, protocol:NRtClientProtocol, promise:Promise<Unit>):Void {
        if (state != Idle) {
            var error = connectionError("Realtime client is already connected or connecting");
            if (promise != null) promise.reject({code: ConnectionError, message: error.message});
            else if (listener != null) listener.onError(error);
            return;
        }
        pendingConnect = promise;
        state = Connecting;
        awaitingDisconnect = false;
        var attempt = ++generation;
        bindTransportCallbacks();
        var started = runTransport(function() {
            var scheme = ssl ? "wss" : "ws";
            var actualPort = port == DEFAULT_PORT ? 7350 : port;
            var url = '$scheme://$host:$actualPort/ws?lang=en&status=${createStatus}&token=${session.getAuthToken()}';
            var transportType = protocol == Protobuf ? Binary : Text;
            transport.connect(url, transportType);
        });
        if (!started && generation == attempt && state == Connecting) {
            onTransportError("Realtime connection could not be started");
        }
    }

    public function isConnecting():Bool return state == Connecting;
    public function isConnected():Bool return state == Connected;

    public function disconnect():Void {
        startDisconnect();
    }

    function startDisconnect():Bool {
        if (state == Idle || state == Disconnecting) return true;
        state = Disconnecting;
        var closingGeneration = generation;
        var started = runTransport(transport.disconnect);
        if (generation == closingGeneration && state == Disconnecting) {
            if (started) {
                awaitingDisconnect = true;
                finishConnection(connectionError("Realtime connection closed"));
            } else {
                onTransportError(CLOSE_ERROR);
            }
        }
        return started;
    }

    public function disconnectAsync():Promise<Unit> {
        var p = new Promise<Unit>();
        if (startDisconnect()) p.resolve(null);
        else p.reject({code: ConnectionError, message: CLOSE_ERROR});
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
        if (state == Disconnecting || (state == Idle && generation > 0)) {
            if (error != null) error(connectionError("Realtime connection is closed"));
            return;
        }
        var cid = "" + (nextCorrelationId++);
        var msg:Dynamic = {cid: cid};
        Reflect.setField(msg, type, body);
        var json = haxe.Json.stringify(msg);
        if (success != null || error != null) {
            pendingCallbacks[cid] = {success: success, error: error};
        }
        var sent = false;
        runTransport(function() { sent = transport.send(json); });
        if (!sent) {
            var callback = pendingCallbacks[cid];
            pendingCallbacks.remove(cid);
            if (callback != null && callback.error != null) callback.error(connectionError("Realtime message could not be sent"));
        }
    }

    function sendHeartbeat():Void {
        // WebSocket-level ping/pong is handled by the transport layer.
        // No need to send JSON heartbeat messages that the server rejects.
    }

    function processMessage(json:String, callbacks:Map<String, PendingRequest>, target:RtClientListenerInterface):Void {
        try {
            var msg:Dynamic = haxe.Json.parse(json);

            // Check if it's a server-initiated event (no cid)
            var hasCid = Reflect.hasField(msg, "cid");
            var msgCid:String = hasCid ? Reflect.field(msg, "cid") : null;

            if (!hasCid || msgCid == null || msgCid == "") {
                dispatchEvent(msg, target);
                return;
            }

            var callback = callbacks[msgCid];
            if (callback == null) return;
            callbacks.remove(msgCid);

            // Check for error
            if (Reflect.hasField(msg, "error")) {
                var errData:Dynamic = Reflect.field(msg, "error");
                var rtError:NRtError = {
                    code: UNKNOWN,
                    message: errData != null && Reflect.hasField(errData, "message") ? Reflect.field(errData, "message") : "Unknown error",
                    context: []
                };
                if (callback.error != null) callback.error(rtError);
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

            if (callback.success != null) callback.success(data);
        } catch (e:Dynamic) {
            // Failed to parse message
        }
    }

    function dispatchEvent(msg:Dynamic, listener:RtClientListenerInterface):Void {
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

    function bindTransportCallbacks():Void {
        var owner = generation;
        transport.setConnectCallback(function() queueTransportEvent(owner, onTransportConnected));
        transport.setDisconnectCallback(function(info) queueTransportEvent(owner, function() onTransportDisconnected(info)));
        transport.setErrorCallback(function(error) queueTransportEvent(owner, function() onTransportError(error)));
        transport.setMessageCallback(function(data) queueTransportEvent(owner, function() onTransportMessage(data)));
    }

    function queueTransportEvent(owner:Int, receive:Void->Void):Void {
        var event = function() {
            if (generation == owner) receive();
        };
        if (transportDepth > 0) transportEvents.push(event);
        else event();
    }

    // Some transports report an error and a close in the same call. Defer
    // application callbacks until the transport has emitted both notifications.
    function runTransport(call:Void->Void):Bool {
        transportDepth++;
        var completed = true;
        try call() catch (_:Dynamic) { completed = false; }
        transportDepth--;
        if (transportDepth == 0) {
            var events = transportEvents;
            transportEvents = [];
            for (event in events) event();
        }
        return completed;
    }

    function onTransportConnected():Void {
        if (state != Connecting) return;
        state = Connected;
        lastHeartbeat = Timer.stamp();
        var promise = pendingConnect;
        pendingConnect = null;
        if (listener != null) notify(listener.onConnect);
        if (promise != null) notify(function() promise.resolve(null));
    }

    function onTransportDisconnected(info:RtClientDisconnectInfo):Void {
        if (state == Idle && !awaitingDisconnect) return;
        awaitingDisconnect = false;
        var reason = info.reason != null && info.reason != "" ? info.reason : "Realtime connection closed";
        finishConnection(connectionError(reason), function(target) target.onDisconnect(info));
    }

    function onTransportError(error:String):Void {
        if (state == Idle) return;
        awaitingDisconnect = true;
        var failure = connectionError(error);
        runTransport(function() {
            // A transport may report the error before it marks the socket closed.
            // Deliver any resulting close only after the error is settled.
            try {
                if (transport.isConnected() || transport.isConnecting()) transport.disconnect();
            } catch (_:Dynamic) {}
            finishConnection(failure, function(target) target.onError(failure));
        });
    }

    function finishConnection(error:NRtError, ?report:RtClientListenerInterface->Void):Void {
        state = Idle;
        var events = messageQueue;
        messageQueue = [];
        var callbacks = pendingCallbacks;
        pendingCallbacks = new Map<String, PendingRequest>();
        var promise = pendingConnect;
        pendingConnect = null;
        var target = listener;

        // Process responses received before the close against the old owners,
        // even if an observer reconnects while one of them is being delivered.
        for (message in events) processMessage(message, callbacks, target);
        if (report != null && target != null) notify(function() report(target));
        if (promise != null) notify(function() promise.reject({code: ConnectionError, message: error.message}));
        for (callback in callbacks) {
            if (callback.error != null) notify(function() callback.error(error));
        }
    }

    static function connectionError(message:String):NRtError {
        return {code: CONNECT_ERROR, message: message, context: []};
    }

    static function notify(callback:Void->Void):Void {
        // An observer must not prevent other requests from settling.
        try callback() catch (_:Dynamic) {}
    }

    function onTransportMessage(data:NBytes):Void {
        if (state != Idle || generation == 0) messageQueue.push(data);
    }
}
