package;

import nakama.*;
import nakama.data.*;
import nakama.realtime.*;
import nakama.transport.*;

/**
 * Test suite for the Nakama Haxe SDK.
 *
 * Requires a running Nakama server at 127.0.0.1:7350
 * (default server key: "defaultkey").
 *
 * Set TEST_EMAIL / TEST_PASSWORD to an existing account
 * to test login without auto-create.
 */
class TestRunner {
    static var passed:Int = 0;
    static var failed:Int = 0;
    static var total:Int = 0;
    static var client:ClientPtr;

    // Placeholder — fill in to test existing-account login.
    static var TEST_EMAIL:String = "test@example.com";
    static var TEST_PASSWORD:String = "testpassword123";

    static function main():Void {
        var params:ClientParameters = {
            serverKey: "defaultkey",
            host: "127.0.0.1",
            port: 7350,
            ssl: false,
            timeoutMs: 10000
        };

        client = ClientFactory.createDefaultClient(params);

        trace("=== Nakama Haxe SDK Test Suite ===");
        trace('SDK Version: ${Nakama.getSdkVersion()}');
        trace('Target: ${params.host}:${params.port}');
        trace("");

        assert(client != null, "Client created");

        runTests();

        trace("");
        trace('=== Results: $passed passed, $failed failed, $total total ===');

        #if sys
        Sys.exit(failed > 0 ? 1 : 0);
        #end
    }

    static function runTests():Void {
        testAuthenticateDevice();
        testAuthenticateEmail();
        testAuthenticateCustom();
        testAuthenticateExistingAccount();
        testSessionRefresh();
        testSessionLogout();
        testGetAccount();
        testAuthenticateDeviceAsync();
        testSocketConnect();
        testSocketChat();
    }

    // ===== Device Authentication =====
    static function testAuthenticateDevice():Void {
        trace("-- Device Authentication --");

        var deviceId = "test-device-" + ts();
        var username = "testuser-device-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        client.authenticateDevice(deviceId, username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "device auth: no error");
        assert(session != null, "device auth: session returned");
        if (session != null) {
            assert(session.getAuthToken().length > 0, "device auth: auth token not empty");
            assert(session.getRefreshToken().length > 0, "device auth: refresh token not empty");
            assert(session.getUserId().length > 0, "device auth: user ID not empty");
            assert(session.isCreated(), "device auth: account just created");
            assert(!session.isExpired(), "device auth: session not expired");
            assert(session.getUsername() == username, "device auth: username matches");

            // Cleanup
            logout(session);
        }
    }

    // ===== Email Authentication =====
    static function testAuthenticateEmail():Void {
        trace("-- Email Authentication --");

        var ts = ts();
        var email = 'test-$ts@example.com';
        var username = 'testuser-email-$ts';
        var session:SessionPtr = null;
        var error:NError = null;

        client.authenticateEmail(email, "testpass123", username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "email auth: no error");
        assert(session != null, "email auth: session returned");
        if (session != null) {
            assert(session.isCreated(), "email auth: account just created");
            assert(session.getUsername() == username, "email auth: username matches");

            // Cleanup
            logout(session);
        }
    }

    // ===== Custom Authentication =====
    static function testAuthenticateCustom():Void {
        trace("-- Custom Authentication --");

        var customId = "test-custom-" + ts();
        var username = "testuser-custom-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        client.authenticateCustom(customId, username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "custom auth: no error");
        assert(session != null, "custom auth: session returned");
        if (session != null) {
            assert(session.isCreated(), "custom auth: account just created");
            assert(session.getUsername() == username, "custom auth: username matches");

            // Cleanup
            logout(session);
        }
    }

    // ===== Existing Account Login (no auto-create) =====
    static function testAuthenticateExistingAccount():Void {
        trace("-- Existing Account Login --");

        // First ensure the account exists by creating it.
        var session:SessionPtr = null;
        client.authenticateEmail(TEST_EMAIL, TEST_PASSWORD, null, true, null,
            function(s) session = s,
            function(e) {}
        );
        tickUntilDone();

        // Now try logging in without auto-create.
        var result:SessionPtr = null;
        var error:NError = null;
        client.authenticateEmail(TEST_EMAIL, TEST_PASSWORD, null, false, null,
            function(s) result = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "existing account: no error");
        assert(result != null, "existing account: session returned");
        if (result != null) {
            assert(result.getAuthToken().length > 0, "existing account: auth token not empty");
            assert(!result.isCreated(), "existing account: NOT just created");
            assert(!result.isExpired(), "existing account: session not expired");

            // Cleanup
            logout(result);
        }
    }

    // ===== Session Refresh =====
    static function testSessionRefresh():Void {
        trace("-- Session Refresh --");

        var deviceId = "test-refresh-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "refresh: initial auth ok");
        assert(session != null, "refresh: initial session ok");

        if (session != null) {
            var refreshed:SessionPtr = null;
            error = null;

            client.authenticateRefresh(session, null,
                function(s) refreshed = s,
                function(e) error = e
            );
            tickUntilDone();

            assert(error == null, "refresh: no error");
            assert(refreshed != null, "refresh: session returned");
            if (refreshed != null) {
                assert(refreshed.getAuthToken().length > 0, "refresh: new token not empty");
            }

            // Cleanup
            logout(session);
        }
    }

    // ===== Session Logout =====
    static function testSessionLogout():Void {
        trace("-- Session Logout --");

        var deviceId = "test-logout-" + ts();
        var session:SessionPtr = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s,
            function(e) {}
        );
        tickUntilDone();
        assert(session != null, "logout: initial session ok");

        if (session != null) {
            var logoutError:NError = null;
            var loggedOut = false;

            client.sessionLogout(session,
                function() loggedOut = true,
                function(e) logoutError = e
            );
            tickUntilDone();

            assert(logoutError == null, "logout: no error");
            assert(loggedOut, "logout: completed");
        }
    }

    // ===== Get Account =====
    static function testGetAccount():Void {
        trace("-- Get Account --");

        var deviceId = "test-account-" + ts();
        var username = "testuser-account-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        client.authenticateDevice(deviceId, username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "account: auth ok");
        assert(session != null, "account: session ok");

        if (session != null) {
            var account:NAccount = null;
            error = null;

            client.getAccount(session,
                function(a) account = a,
                function(e) error = e
            );
            tickUntilDone();

            assert(error == null, "account: getAccount no error");
            assert(account != null, "account: account returned");
            if (account != null) {
                assert(account.user != null, "account: user in account");
                if (account.user != null) {
                    assert(account.user.username == username, "account: username matches");
                    assert(account.user.id.length > 0, "account: user id not empty");
                }
            }

            // Cleanup
            logout(session);
        }
    }

    // ===== Async Device Auth =====
    static function testAuthenticateDeviceAsync():Void {
        trace("-- Async Device Auth (Promise) --");

        var deviceId = "test-async-" + ts();
        var username = "testuser-async-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        var promise = client.authenticateDeviceAsync(deviceId, username, true, null);
        promise.then(
            function(s) session = s,
            function(e) error = e
        );
        tickUntilDone();

        assert(error == null, "async: no error");
        assert(session != null, "async: session returned");
        if (session != null) {
            assert(session.getUserId().length > 0, "async: user ID not empty");
            assert(session.getUsername() == username, "async: username matches");

            // Cleanup
            logout(session);
        }
    }

    // ===== Socket Connect =====
    static function testSocketConnect():Void {
        trace("-- Socket Connect --");

        var deviceId = "test-socket-" + ts();
        var session:SessionPtr = null;
        var authError:NError = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s,
            function(e) authError = e
        );
        tickUntilDone();
        assert(authError == null, "socket: auth ok");
        assert(session != null, "socket: session ok");
        if (session == null) return;

        var rtClient = client.createRtClient();
        assert(rtClient != null, "socket: rtClient created");

        var onConnectFired = false;
        var onDisconnectFired = false;
        var listener = new RtDefaultClientListener();
        listener.connectCallback = function() { onConnectFired = true; };
        listener.disconnectCallback = function(info) { onDisconnectFired = true; };
        listener.errorCallback = function(err) { trace('  [SOCKET ERROR] ${err.message}'); };
        rtClient.setListener(listener);

        rtClient.connect(session, true);
        assert(rtClient.isConnecting() || rtClient.isConnected(), "socket: connecting or connected");

        var start = haxe.Timer.stamp();
        while (!onConnectFired && (haxe.Timer.stamp() - start < 10)) {
            client.tick();
            Sys.sleep(0.05);
        }
        assert(onConnectFired, "socket: onConnect fired");
        assert(rtClient.isConnected(), "socket: isConnected true");

        rtClient.disconnect();
        var t0 = haxe.Timer.stamp();
        while (!onDisconnectFired && (haxe.Timer.stamp() - t0 < 3)) {
            client.tick();
            Sys.sleep(0.05);
        }
        assert(onDisconnectFired, "socket: onDisconnect fired");
        assert(!rtClient.isConnected(), "socket: isConnected false");

        // Cleanup
        logout(session);
    }

    // ===== Socket Chat =====
    static function testSocketChat():Void {
        trace("-- Socket Chat --");

        var deviceId = "test-chat-" + ts();
        var session:SessionPtr = null;
        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s,
            function(e) {}
        );
        tickUntilDone();
        assert(session != null, "chat: auth ok");
        if (session == null) return;

        var rtClient = client.createRtClient();
        var connected = false;
        var listener = new RtDefaultClientListener();
        listener.connectCallback = function() { connected = true; };
        rtClient.setListener(listener);
        rtClient.connect(session, true);

        var start = haxe.Timer.stamp();
        while (!connected && (haxe.Timer.stamp() - start < 10)) {
            client.tick();
            Sys.sleep(0.05);
        }
        assert(connected, "chat: connected");
        if (!connected) return;

        var channelJoined = false;
        var channel:NChannel = null;
        rtClient.joinChat("testroom", ROOM, true, false,
            function(ch) { channelJoined = true; channel = ch; },
            function(e) { trace('  [CHAT ERROR] ${e.message}'); }
        );

        var t0 = haxe.Timer.stamp();
        while (!channelJoined && (haxe.Timer.stamp() - t0 < 5)) {
            client.tick();
            Sys.sleep(0.05);
        }
        assert(channelJoined, "chat: channel joined");
        if (channel != null) {
            assert(channel.id.length > 0, "chat: channel has id");
        }

        // Send a message
        var msgAcked = false;
        var msgError = false;
        if (channel != null) {
            rtClient.writeChatMessage(channel.id, '{"message":"Hello from Haxe test!"}',
                function(ack) { msgAcked = true; },
                function(e) { msgError = true; trace('  [MSG ERROR] ${e.message}'); }
            );

            var t1 = haxe.Timer.stamp();
            while (!msgAcked && !msgError && (haxe.Timer.stamp() - t1 < 5)) {
                client.tick();
                Sys.sleep(0.05);
            }
            assert(msgAcked, "chat: message sent");
        }

        // Leave channel
        if (channel != null) {
            var left = false;
            rtClient.leaveChat(channel.id,
                function() { left = true; },
                function(e) {}
            );

            var t2 = haxe.Timer.stamp();
            while (!left && (haxe.Timer.stamp() - t2 < 3)) {
                client.tick();
                Sys.sleep(0.05);
            }
            assert(left, "chat: channel left");
        }

        rtClient.disconnect();
        tickUntilDone();

        // Cleanup
        logout(session);
    }

    // ===== Helpers =====

    /** Short timestamp string for generating unique test IDs. */
    static inline function ts():String {
        return Std.string(haxe.Timer.stamp()).substr(0, 10);
    }

    /** Log out a session. Does not assert (best-effort cleanup). */
    static function logout(session:SessionPtr):Void {
        if (session == null) return;
        client.sessionLogout(session,
            function() {},
            function(e) {}
        );
        tickUntilDone(2);
    }

    /** Tick the client loop until pending requests drain or timeout. */
    static function tickUntilDone(?timeoutS:Float = 5.0):Void {
        var start = haxe.Timer.stamp();
        while (haxe.Timer.stamp() - start < timeoutS) {
            client.tick();
            Sys.sleep(0.02);
        }
    }

    static function assert(condition:Bool, message:String):Void {
        total++;
        if (condition) {
            passed++;
            trace('  [PASS] $message');
        } else {
            failed++;
            trace('  [FAIL] $message');
        }
    }
}
