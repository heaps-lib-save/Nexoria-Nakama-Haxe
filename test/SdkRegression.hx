package;

import haxe.Int64;
import haxe.Json;
import haxe.crypto.Base64;
import haxe.io.Bytes;
import nakama.ClientFactory;
import nakama.ClientParameters;
import nakama.Types.ErrorCode;
import nakama.Promise;
import nakama.Session;
import nakama.Unit;
import nakama.realtime.RtClient;
import nakama.realtime.RtClientDisconnectInfo;
import nakama.transport.RtTransportInterface;
#if js
import nakama.transport.HttpTransportInterface.HttpTransportPtr;
#else
import nakama.transport.WebSocketFrame;
import nakama.transport.WebSocketTransport;
import sys.net.Host;
import sys.net.Socket;
#end

class SdkRegression {
    static function main():Void {
        #if js
        js.Browser.window.addEventListener("error", event -> reportBrowserFailure(Std.string(event.error)));
        #end
        checkSessionExpiry();
        checkRealtimeCompletion();
        checkFailedDisconnect();
        #if js
        checkBrowserHttp();
        #else
        checkRefusedConnection();
        checkIdleWebSocket();
        Sys.println("SDK_REGRESSION_PASS");
        #end
    }

    static function checkSessionExpiry():Void {
        var issuedAt = Int64.parseString("2200000000000");
        var accessExpires = Int64.parseString("2200000060000");
        var refreshExpires = Int64.parseString("2200000120000");
        var access = token({iat: 2200000000.0, exp: 2200000060.0, usn: "regression"});
        var refresh = token({exp: 2200000120.0});
        var session = Session.restoreSession(access, refresh);
        check(session.getCreateTime() == issuedAt, "JWT iat must be converted to milliseconds");
        check(session.getExpireTime() == accessExpires, "JWT exp must retain its full millisecond value");
        check(!session.isExpiredAt(accessExpires - 1), "access token must remain valid before exp");
        check(session.isExpiredAt(accessExpires), "access token must expire at exp");
        check(!session.isRefreshExpiredAt(accessExpires), "refresh must remain valid after access expiry");
        check(session.isRefreshExpiredAt(refreshExpires), "refresh must expire at its own exp");
        check(Session.restoreSession(access, null).isRefreshExpiredAt(issuedAt), "missing refresh must be expired");
        check(Session.restoreSession(access, "invalid").isRefreshExpiredAt(issuedAt), "invalid refresh must be expired");
    }

    static function checkRealtimeCompletion():Void {
        var promise = new Promise<Unit>();
        promise.resolve(null);
        var nullCompletions = 0;
        promise.then(_ -> nullCompletions++);
        promise.resolve(null);
        check(nullCompletions == 1, "late listener must receive a successful null result once");

        var transport = new ProbeRtTransport();
        var client = new RtClient("localhost", 7350, false, transport);
        var session = Session.restoreSession(token({exp: 2200000060.0}), null);

        var handshakeFailures = 0;
        client.connectAsync(session, false).then(_ -> fail("failed handshake resolved"), _ -> handshakeFailures++);
        transport.failHandshake();
        transport.disconnect();
        client.tick();
        check(handshakeFailures == 1, "error followed by close must reject a handshake once");

        var closedHandshakes = 0;
        client.connectAsync(session, false).then(_ -> fail("closed handshake resolved"), _ -> closedHandshakes++);
        transport.disconnect();
        client.tick();
        check(closedHandshakes == 1, "close before open must reject a handshake");

        var openCompletions = 0;
        client.connectAsync(session, false).then(_ -> openCompletions++, error -> fail(error.message));
        check(openCompletions == 0, "handshake must remain pending before open");
        transport.open();
        client.tick();
        check(openCompletions == 1, "open must resolve the handshake");

        var failedSends = 0;
        transport.sendAllowed = false;
        client.rpcAsync("failed-send").then(_ -> fail("failed send resolved"), _ -> failedSends++);
        check(failedSends == 1, "failed send must reject the RPC");

        var disconnectedRequests = 0;
        transport.sendAllowed = true;
        client.rpcAsync("pending").then(_ -> fail("disconnected RPC resolved"), _ -> disconnectedRequests++);
        transport.disconnect();
        client.tick();
        check(disconnectedRequests == 1, "connection close must reject pending RPCs once");

        client.connectAsync(session, false);
        transport.open();
        client.tick();
        var receivedPayload:String = null;
        client.rpcAsync("echo").then(result -> receivedPayload = result.payload, error -> fail(error.message));
        var request = Json.parse(transport.lastMessage);
        transport.deliver(Json.stringify({cid: request.cid, rpc: {id: "echo", payload: "reply"}}));
        client.tick();
        check(receivedPayload == "reply", "reconnected RPC must receive its correlated response");
    }

    static function checkFailedDisconnect():Void {
        var transport = new ProbeRtTransport();
        var client = new RtClient("localhost", 7350, false, transport);
        client.connect(Session.restoreSession(token({exp: 2200000060.0}), null), false);
        transport.open();
        var requestFailures = 0;
        client.rpcAsync("pending").then(_ -> fail("pending RPC resolved after failed disconnect"), _ -> requestFailures++);
        transport.disconnectThrows = true;
        var disconnectFailure:NError = null;
        client.disconnectAsync().then(_ -> fail("failed disconnect resolved"), error -> disconnectFailure = error);
        check(disconnectFailure != null && disconnectFailure.code == ConnectionError, "failed disconnect must report ConnectionError");
        check(requestFailures == 1, "failed disconnect must reject pending RPCs once");
    }

    #if js
    static function checkBrowserHttp():Void {
        var transport = ClientFactory.createDefaultHttpTransport();
        transport.setBaseUri(js.Browser.location.origin);
        transport.setTimeout(3000);
        checkBrowserMethod(transport, [GET, POST, PUT, DEL], 0);
    }

    static function checkBrowserMethod(transport:HttpTransportPtr, methods:Array<NHttpReqMethod>, index:Int):Void {
        if (index == methods.length) {
            var client = ClientFactory.createDefaultClient(parameters(js.Browser.location.hostname, Std.parseInt(js.Browser.location.port)));
            checkBrowserAuth(client, [
                {device: "empty-response", code: InternalError},
                {device: "invalid-response", code: InternalError},
                {device: "invalid-token", code: InternalError},
                {device: "closed-connection", code: ConnectionError},
            ]);
            return;
        }
        var method = methods[index];
        var data = "请求内容";
        var sendsBody = method == POST || method == PUT;
        transport.request({
            method: method,
            path: "/regression-wire",
            headers: ["X-Nexoria-Regression" => "fixture"],
            queryArgs: ["player" => "名字& ?"],
            body: sendsBody ? data : ""
        }, response -> {
            check(response.statusCode == 200, 'HTTP ${method} must reach the browser fixture');
            var wire = Json.parse(response.body);
            var verb = method == DEL ? "DELETE" : Std.string(method);
            check(wire.method == verb && wire.header == "fixture", 'HTTP ${verb} must preserve its method and header');
            check(wire.player == "名字& ?" && wire.body == (sendsBody ? data : ""), 'HTTP ${verb} must preserve its query and body');
            checkBrowserMethod(transport, methods, index + 1);
        });
        transport.tick();
    }

    static function checkBrowserAuth(client:ClientPtr, cases:Array<{device:String, code:ErrorCode}>):Void {
        var fixture = cases.shift();
        if (fixture == null) {
            client.authenticateDeviceAsync("expired-token").then(session -> {
                check(session.isExpired(), "an expired token must still return a session");
                check(session.isRefreshExpired(), "authentication must accept a missing refresh token");
                js.Browser.document.body.textContent = "SDK_REGRESSION_PASS";
            }, error -> fail(error.message));
            client.tick();
            return;
        }
        client.authenticateDeviceAsync(fixture.device).then(_ -> fail('${fixture.device} unexpectedly succeeded'), error -> {
            check(error.code == fixture.code, '${fixture.device} must return ${fixture.code}');
            check(error.message != null && error.message.length > 0, '${fixture.device} must return a diagnostic');
            checkBrowserAuth(client, cases);
        });
        client.tick();
    }

    static function reportBrowserFailure(message:String):Void {
        js.Browser.document.body.textContent = "SDK_REGRESSION_FAIL: " + message;
    }
    #else
    static function checkRefusedConnection():Void {
        var socket = bindLoopback();
        var client = ClientFactory.createDefaultClient(parameters("127.0.0.1", socket.host().port));
        var failure:NError = null;
        client.authenticateDeviceAsync("regression-device").then(_ -> fail("refused connection resolved"), error -> failure = error);
        socket.close();
        client.tick();
        check(failure != null && failure.code == ConnectionError, "a refused connection must reach the caller as ConnectionError");
    }

    static function checkIdleWebSocket():Void {
        var server = bindLoopback();
        server.listen(1);
        var transport = new WebSocketTransport();
        var failure:String = null;
        transport.setErrorCallback(message -> failure = message);
        transport.connect('ws://127.0.0.1:${server.host().port}/ws', Text);
        check(Socket.select([server], [], [], 2).read.length > 0, "WebSocket fixture must accept the connection");
        var peer = server.accept();
        peer.setTimeout(2);
        transport.tick();
        var key = "";
        var prefix = "Sec-WebSocket-Key: ";
        var line = peer.input.readLine();
        while (line != "") {
            if (StringTools.startsWith(line, prefix)) key = line.substr(prefix.length);
            line = peer.input.readLine();
        }
        check(key != "", "WebSocket handshake must send a key");
        var accept = WebSocketFrame.computeAcceptKey(key);
        peer.output.writeString("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n");
        peer.output.flush();
        transport.tick();
        peer.output.writeString('Connection: Upgrade\r\nSec-WebSocket-Accept: $accept\r\n\r\n');
        peer.output.flush();
        var deadline = haxe.Timer.stamp() + 2;
        while (transport.isConnecting() && haxe.Timer.stamp() < deadline) {
            transport.tick();
            Sys.sleep(0.005);
        }
        check(transport.isConnected(), "WebSocket fixture must complete the handshake");
        transport.tick();
        check(transport.isConnected() && failure == null, "an idle, open WebSocket must remain connected");

        var received:String = null;
        transport.setMessageCallback(message -> received = message);
        peer.output.write(WebSocketFrame.encodeFrame(WebSocketFrame.OP_TEXT, Bytes.ofString("reply"), false));
        peer.output.flush();
        deadline = haxe.Timer.stamp() + 2;
        while (received == null && failure == null && haxe.Timer.stamp() < deadline) {
            transport.tick();
            Sys.sleep(0.005);
        }
        check(received == "reply" && failure == null, "WebSocket must deliver a new frame after an idle tick");
        peer.close();
        deadline = haxe.Timer.stamp() + 2;
        while (transport.isConnected() && haxe.Timer.stamp() < deadline) {
            transport.tick();
            Sys.sleep(0.005);
        }
        server.close();
        check(!transport.isConnected(), "closing the peer must end the WebSocket connection");
    }

    static function bindLoopback():Socket {
        var socket = new Socket();
        socket.bind(new Host("127.0.0.1"), 0);
        return socket;
    }
    #end

    static function parameters(host:String, port:Int):ClientParameters {
        return {serverKey: "fixture-key", host: host, port: port, ssl: false, timeoutMs: 3000};
    }

    static function token(claims:Dynamic):String {
        var encoded = Base64.urlEncode(Bytes.ofString(Json.stringify(claims)));
        return "e30." + encoded + ".fixture";
    }

    static function check(condition:Bool, message:String):Void {
        if (!condition) fail(message);
    }

    static function fail(message:String):Void {
        #if js
        reportBrowserFailure(message);
        #end
        throw message;
    }
}

private class ProbeRtTransport implements RtTransportInterface {
    public var sendAllowed:Bool = true;
    public var disconnectThrows:Bool = false;
    public var lastMessage:String;
    var connecting:Bool = false;
    var connected:Bool = false;
    var timeoutMs:Int = 0;
    var onOpen:RtConnectCallback;
    var onClose:RtDisconnectCallback;
    var onError:RtTransportErrorCallback;
    var onMessage:RtMessageCallback;

    public function new() {}
    public function setConnectCallback(callback:RtConnectCallback):Void onOpen = callback;
    public function setDisconnectCallback(callback:RtDisconnectCallback):Void onClose = callback;
    public function setErrorCallback(callback:RtTransportErrorCallback):Void onError = callback;
    public function setMessageCallback(callback:RtMessageCallback):Void onMessage = callback;
    public function setActivityTimeout(value:Int):Void timeoutMs = value;
    public function getActivityTimeout():Int return timeoutMs;
    public function tick():Void {}
    public function connect(url:String, type:NRtTransportType):Void connecting = true;
    public function isConnected():Bool return connected;
    public function isConnecting():Bool return connecting;

    public function open():Void {
        connecting = false;
        connected = true;
        onOpen();
    }

    public function disconnect():Void {
        if (disconnectThrows) throw new haxe.Exception("fixture disconnect failed");
        connecting = false;
        connected = false;
        onClose({code: 1006, reason: "fixture closed", remote: true});
    }

    public function failHandshake():Void onError("fixture handshake failed");
    public function deliver(message:String):Void onMessage(message);

    public function send(data:NBytes):Bool {
        lastMessage = data;
        return sendAllowed;
    }
}
