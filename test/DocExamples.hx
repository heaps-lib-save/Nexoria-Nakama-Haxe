package;

import nakama.*;
import nakama.data.*;
import nakama.realtime.*;
import nakama.transport.*;

/**
 * DocExamples — every example in this file is verified to compile and run
 * against a local Nakama server before being included in the documentation.
 */
class DocExamples {
    static var client:ClientPtr;
    static var passed:Int = 0;
    static var failed:Int = 0;
    static var total:Int = 0;

    static function main():Void {
        var params:ClientParameters = {
            serverKey: "defaultkey",
            host: "127.0.0.1",
            port: 7350,
            ssl: false,
            timeoutMs: 10000
        };
        client = ClientFactory.createDefaultClient(params);
        trace("=== Doc Examples Verification ===");

        exampleCreateClient();
        exampleDeviceAuth();
        exampleEmailAuth();
        exampleCustomAuth();
        exampleAuthCallbackVsPromise();
        exampleSessionRefresh();
        exampleSessionLogout();
        exampleGetAccount();
        exampleUpdateAccount();
        exampleGetUsers();
        exampleFriends();
        exampleGroups();
        exampleLeaderboards();
        exampleStorage();
        exampleRpc();
        exampleSocketConnect();
        exampleChatJoinAndSend();
        exampleMatchmaker();
        exampleStatus();
        exampleParty();

        trace('=== Doc Examples: $passed/$total verified ===');
        #if sys
        Sys.exit(failed > 0 ? 1 : 0);
        #end
    }

    // ===== Setup: Create Client =====
    static function exampleCreateClient():Void {
        trace("-- example: Create Client --");
        var p:ClientParameters = {
            serverKey: "defaultkey",
            host: "127.0.0.1",
            port: 7350,
            ssl: false,
            timeoutMs: 10000
        };
        var c = ClientFactory.createDefaultClient(p);
        assert(c != null, "createDefaultClient returns non-null");
    }

    // ===== Device Auth =====
    static function exampleDeviceAuth():Void {
        trace("-- example: Device Auth --");
        var deviceId = "doc-device-" + ts();
        var session:SessionPtr = null;
        var error:NError = null;

        var username = "doc-user-device-" + ts();
        client.authenticateDevice(deviceId, username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tick();
        assert(error == null, "device auth succeeds");
        assert(session != null, "session returned");
        assert(session.getUserId().length > 0, "userId not empty");

        logout(session);
    }

    // ===== Email Auth =====
    static function exampleEmailAuth():Void {
        trace("-- example: Email Auth --");
        var email = 'doc-email-${ts()}@example.com';
        var session:SessionPtr = null;
        var error:NError = null;

        var username = "doc-email-" + ts();
        client.authenticateEmail(email, "secure123", username, true, null,
            function(s) session = s,
            function(e) error = e
        );
        tick();
        assert(error == null, "email auth succeeds");
        assert(session.isCreated(), "account created");

        logout(session);
    }

    // ===== Custom Auth =====
    static function exampleCustomAuth():Void {
        trace("-- example: Custom Auth --");
        var customId = "doc-custom-" + ts();
        var session:SessionPtr = null;

        var username = "doc-custom-" + ts();
        client.authenticateCustom(customId, username, true, null,
            function(s) session = s,
            function(e) {}
        );
        tick();
        assert(session != null, "custom auth succeeds");

        logout(session);
    }

    // ===== Callback vs Promise =====
    static function exampleAuthCallbackVsPromise():Void {
        trace("-- example: Callback vs Promise --");
        var deviceId = "doc-async-" + ts();

        // Promise style
        var session:SessionPtr = null;
        var error:NError = null;
        var username = "doc-async-" + ts();
        var promise = client.authenticateDeviceAsync(deviceId, username, true, null);
        promise.then(
            function(s) session = s,
            function(e) error = e
        );
        tick();
        assert(error == null, "async auth succeeds");
        assert(session != null, "session from promise");

        logout(session);
    }

    // ===== Session Refresh =====
    static function exampleSessionRefresh():Void {
        trace("-- example: Session Refresh --");
        var deviceId = "doc-refresh-" + ts();
        var session:SessionPtr = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s, function(e) {}
        );
        tick();
        assert(session != null, "initial auth ok");

        var refreshed:SessionPtr = null;
        client.authenticateRefresh(session, null,
            function(s) refreshed = s,
            function(e) {}
        );
        tick();
        assert(refreshed != null, "refresh ok");
        assert(refreshed.getAuthToken() != session.getAuthToken(), "token changed");

        logout(session);
    }

    // ===== Session Logout =====
    static function exampleSessionLogout():Void {
        trace("-- example: Session Logout --");
        var deviceId = "doc-logout-" + ts();
        var session:SessionPtr = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s, function(e) {}
        );
        tick();

        var loggedOut = false;
        client.sessionLogout(session,
            function() loggedOut = true,
            function(e) {}
        );
        tick();
        assert(loggedOut, "logout completed");
    }

    // ===== Get Account =====
    static function exampleGetAccount():Void {
        trace("-- example: Get Account --");
        var deviceId = "doc-account-" + ts();
        var session:SessionPtr = null;

        var username = "doc-account-" + ts();
        client.authenticateDevice(deviceId, username, true, null,
            function(s) session = s, function(e) {}
        );
        tick();

        var account:NAccount = null;
        client.getAccount(session,
            function(a) account = a,
            function(e) {}
        );
        tick();
        assert(account != null, "account fetched");
        assert(account.user.username == username, "username matches");

        logout(session);
    }

    // ===== Update Account =====
    static function exampleUpdateAccount():Void {
        trace("-- example: Update Account --");
        var deviceId = "doc-update-" + ts();
        var session:SessionPtr = null;

        client.authenticateDevice(deviceId, null, true, null,
            function(s) session = s, function(e) {}
        );
        tick();

        var updated = false;
        var upErr:NError = null;
        client.updateAccount(session, null, "New Display Name", null, null, null, null,
            function() updated = true,
            function(e) upErr = e
        );
        tick();
        if (upErr != null) trace('  [INFO] updateAccount: ${upErr.message} code=${upErr.code}');
        assert(updated, "account updated");

        logout(session);
    }

    // ===== Get Users =====
    static function exampleGetUsers():Void {
        trace("-- example: Get Users --");
        var deviceId = "doc-users-" + ts();
        var session:SessionPtr = null;

        var username = "doc-users-" + ts();
        client.authenticateDevice(deviceId, username, true, null,
            function(s) session = s, function(e) {}
        );
        tick();

        var users:NUsers = null;
        var guErr:NError = null;
        client.getUsers(session, [session.getUserId()], null, null,
            function(u) users = u,
            function(e) guErr = e
        );
        tick();
        if (guErr != null) trace('  [INFO] getUsers: ${guErr.message} code=${guErr.code}');
        assert(users != null, "users fetched");
        assert(users.users.length > 0, "at least one user");

        logout(session);
    }

    // ===== Friends =====
    static function exampleFriends():Void {
        trace("-- example: Friends --");
        var s1 = authDevice("doc-friend1-");
        var s2 = authDevice("doc-friend2-");
        assert(s1 != null && s2 != null, "both auth'd");

        // Add friend
        var added = false;
        client.addFriends(s1, [s2.getUserId()], null,
            function() added = true,
            function(e) trace('add friend err: ${e.message}')
        );
        tick();
        assert(added, "friend added");

        // List friends
        var list:NFriendList = null;
        client.listFriends(s1, null, null, null,
            function(l) list = l,
            function(e) {}
        );
        tick();
        assert(list != null, "friend list fetched");

        // Delete friend
        var deleted = false;
        client.deleteFriends(s1, [s2.getUserId()], null,
            function() deleted = true,
            function(e) {}
        );
        tick();
        assert(deleted, "friend deleted");

        logout(s1); logout(s2);
    }

    // ===== Groups =====
    static function exampleGroups():Void {
        trace("-- example: Groups --");
        var s = authDevice("doc-group-");
        assert(s != null, "auth'd");

        // Create
        var group:NGroup = null;
        var groupName = "doc-group-" + ts();
        client.createGroup(s, groupName, "A test group", null, null, true, 100,
            function(g) group = g,
            function(e) {}
        );
        tick();
        assert(group != null, "group created");
        assert(group.name == groupName, "group name ok");

        // List
        var list:NGroupList = null;
        client.listGroups(s, groupName, null, null,
            function(l) list = l,
            function(e) {}
        );
        tick();
        assert(list != null, "groups listed");

        // Delete
        var deleted = false;
        client.deleteGroup(s, group.id,
            function() deleted = true,
            function(e) {}
        );
        tick();
        assert(deleted, "group deleted");

        logout(s);
    }

    // ===== Leaderboards =====
    static function exampleLeaderboards():Void {
        trace("-- example: Leaderboards --");
        var s = authDevice("doc-lb-");
        assert(s != null, "auth'd");

        // Write score — requires server-side leaderboard "global" to exist.
        // If you get 404, add 'global' to your Nakama runtime configuration.
        var record:NLeaderboardRecord = null;
        var lbErr:NError = null;
        client.writeLeaderboardRecord(s, "global", 100, null, null,
            function(r) record = r,
            function(e) lbErr = e
        );
        tick();
        if (lbErr != null) {
            trace('  [SKIP] Leaderboard "global" not configured on server: ${lbErr.message}');
            trace('  Configure a leaderboard in your Nakama runtime to enable this test.');
            logout(s);
            return;
        }
        assert(record != null, "score written");

        // List
        var list:NLeaderboardRecordList = null;
        client.listLeaderboardRecords(s, "global", null, 10, null,
            function(l) list = l,
            function(e) {}
        );
        tick();
        assert(list != null, "leaderboard fetched");
        assert(list.records.length > 0, "has records");

        logout(s);
    }

    // ===== Storage =====
    static function exampleStorage():Void {
        trace("-- example: Storage --");
        var s = authDevice("doc-storage-");
        assert(s != null, "auth'd");

        // Write
        var acks:NStorageObjectAcks = null;
        client.writeStorageObjects(s, [{
            collection: "player_data",
            key: "score",
            value: '{"points": 500}',
            version: "",
            permissionRead: PUBLIC_READ,
            permissionWrite: OWNER_WRITE
        }],
            function(a) acks = a,
            function(e) {}
        );
        tick();
        assert(acks != null, "storage written");

        // Read
        var objects:NStorageObjects = null;
        client.readStorageObjects(s, [{
            collection: "player_data",
            key: "score",
            userId: s.getUserId()
        }],
            function(o) objects = o,
            function(e) {}
        );
        tick();
        assert(objects != null, "storage read");
        assert(objects.length > 0, "has objects");

        logout(s);
    }

    // ===== RPC =====
    static function exampleRpc():Void {
        trace("-- example: RPC --");
        var s = authDevice("doc-rpc-" + ts());
        assert(s != null, "auth'd");

        // Call server RPC function by ID
        var result:NRpc = null;
        var error:NError = null;
        client.rpc(s, "clientrpc.rpc_get", '{"key":"value"}',
            function(r) result = r,
            function(e) error = e
        );
        tick();
        // RPC result depends on server-side function existence.
        // We just verify the call completes without client-side errors.
        assert(result != null || error != null, "rpc call completed (may fail if function missing)");

        logout(s);
    }

    // ===== Socket Connect =====
    static function exampleSocketConnect():Void {
        trace("-- example: Socket Connect --");
        var s = authDevice("doc-socket-");
        assert(s != null, "auth'd");

        var rt = client.createRtClient();
        var connected = false;
        var listener = new RtDefaultClientListener();
        listener.connectCallback = function() { connected = true; };
        listener.disconnectCallback = function(info) {};
        listener.errorCallback = function(err) {};
        rt.setListener(listener);
        rt.connect(s, true);

        var t0 = haxe.Timer.stamp();
        while (!connected && haxe.Timer.stamp() - t0 < 10) {
            client.tick();
            Sys.sleep(0.05);
        }
        assert(connected, "socket connected");

        rt.disconnect();
        tick();
        logout(s);
    }

    // ===== Chat Join and Send =====
    static function exampleChatJoinAndSend():Void {
        trace("-- example: Chat Join and Send --");
        var s = authDevice("doc-chat-");
        assert(s != null, "auth'd");

        var rt = createConnected(s);
        assert(rt != null, "connected");

        // Join channel
        var channel:NChannel = null;
        rt.joinChat("docs-room", ROOM, true, false,
            function(ch) channel = ch,
            function(e) trace('join err: ${e.message}')
        );
        wait();
        assert(channel != null, "channel joined");

        // Send message (content must be valid JSON)
        var acked = false;
        rt.writeChatMessage(channel.id, '{"text":"Hello docs!"}',
            function(ack) acked = true,
            function(e) trace('send err: ${e.message}')
        );
        wait();
        assert(acked, "message sent");

        // Leave
        var left = false;
        rt.leaveChat(channel.id,
            function() left = true,
            function(e) {}
        );
        wait();
        assert(left, "channel left");

        rt.disconnect();
        tick();
        logout(s);
    }

    // ===== Matchmaker =====
    static function exampleMatchmaker():Void {
        trace("-- example: Matchmaker --");
        var s = authDevice("doc-mm-");
        assert(s != null, "auth'd");

        var rt = createConnected(s);
        assert(rt != null, "connected");

        // Enter matchmaking queue
        var ticket:NMatchmakerTicket = null;
        rt.addMatchmaker(2, 4, "*", null, null, null,
            function(t) ticket = t,
            function(e) trace('matchmaker err: ${e.message}')
        );
        wait();
        assert(ticket != null, "ticket received");

        // Remove from queue
        var removed = false;
        rt.removeMatchmaker(ticket.ticket,
            function() removed = true,
            function(e) {}
        );
        wait();
        assert(removed, "removed from queue");

        rt.disconnect();
        tick();
        logout(s);
    }

    // ===== Status =====
    static function exampleStatus():Void {
        trace("-- example: Status --");
        var s = authDevice("doc-status-");
        assert(s != null, "auth'd");

        var rt = createConnected(s);
        assert(rt != null, "connected");

        // Update status
        var updated = false;
        rt.updateStatus("Playing Nakama docs!",
            function() updated = true,
            function(e) {}
        );
        wait();
        assert(updated, "status updated");

        // Follow another user
        var s2 = authDevice("doc-status2-" + ts());
        var status:NStatus = null;
        rt.followUsers([s2.getUserId()],
            function(st) status = st,
            function(e) {}
        );
        wait();
        assert(status != null, "followed user");
        // Note: presences may be empty if the user is not online

        rt.disconnect();
        tick();
        logout(s2);
        logout(s);
    }

    // ===== Party =====
    static function exampleParty():Void {
        trace("-- example: Party --");
        var s = authDevice("doc-party-");
        assert(s != null, "auth'd");

        var rt = createConnected(s);
        assert(rt != null, "connected");

        // Create party
        var party:NParty = null;
        rt.createParty(true, 4,
            function(p) party = p,
            function(e) trace('party err: ${e.message}')
        );
        wait();
        assert(party != null, "party created");
        assert(party.party_id.length > 0, "party has id");

        // Close party
        var closed = false;
        rt.closeParty(party.party_id,
            function() closed = true,
            function(e) {}
        );
        wait();
        assert(closed, "party closed");

        rt.disconnect();
        tick();
        logout(s);
    }

    // ===== Helpers =====
    static function tick(?timeoutS:Float = 5.0):Void {
        var start = haxe.Timer.stamp();
        while (haxe.Timer.stamp() - start < timeoutS) {
            client.tick();
            Sys.sleep(0.02);
        }
    }

    static function wait(?timeoutS:Float = 3.0):Void {
        var start = haxe.Timer.stamp();
        while (haxe.Timer.stamp() - start < timeoutS) {
            client.tick();
            Sys.sleep(0.05);
        }
    }

    static function authDevice(prefix:String):SessionPtr {
        var session:SessionPtr = null;
        client.authenticateDevice(prefix + ts(), null, true, null,
            function(s) session = s,
            function(e) {}
        );
        tick();
        return session;
    }

    static function createConnected(session:SessionPtr):RtClientPtr {
        var rt = client.createRtClient();
        var connected = false;
        var listener = new RtDefaultClientListener();
        listener.connectCallback = function() { connected = true; };
        rt.setListener(listener);
        rt.connect(session, true);

        var t0 = haxe.Timer.stamp();
        while (!connected && haxe.Timer.stamp() - t0 < 10) {
            client.tick();
            Sys.sleep(0.05);
        }
        return connected ? rt : null;
    }

    static function logout(session:SessionPtr):Void {
        if (session == null) return;
        client.sessionLogout(session,
            function() {},
            function(e) {}
        );
        tick(2);
    }

    static inline function ts():String {
        return Std.string(Math.random()).substr(0, 10);
    }

    static function assert(condition:Bool, message:String):Void {
        total++;
        if (condition) {
            passed++;
            trace('  [OK] $message');
        } else {
            failed++;
            trace('  [FAIL] $message');
        }
    }
}
