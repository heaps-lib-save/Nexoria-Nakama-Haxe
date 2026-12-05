# Nakama Haxe SDK — API Reference

Full API reference with verified runnable examples for the Nakama Haxe client SDK.

## Installation

```bash
haxelib dev nakama /path/to/nakama-haxe
```

## Quick Start

```haxe
import nakama.*;
import nakama.transport.*;

class Main {
    static function main():Void {
        var client = ClientFactory.createDefaultClient({
            serverKey: "defaultkey",
            host: "127.0.0.1",
            port: 7350,
            ssl: false,
            timeoutMs: 10000
        });

        // Authenticate
        var session:SessionPtr = null;
        client.authenticateDevice("my-device-id", "PlayerOne", true, null,
            function(s) session = s,
            function(e) trace('Error: ${e.message}')
        );

        // Pump the client until the request completes
        var start = haxe.Timer.stamp();
        while (session == null && haxe.Timer.stamp() - start < 5) {
            client.tick();
            Sys.sleep(0.02);
        }
        trace('User ID: ${session.getUserId()}');
    }
}
```

Build and run:

```bash
haxe -cp src --hl bin/main.hl -main Main
hl bin/main.hl
```

---

## Table of Contents

1. [Client Setup](#client-setup)
2. [Authentication](#authentication)
3. [Session Management](#session-management)
4. [Account](#account)
5. [Users](#users)
6. [Friends](#friends)
7. [Groups](#groups)
8. [Leaderboards](#leaderboards)
9. [Storage](#storage)
10. [RPC](#rpc)
11. [Realtime Socket](#realtime-socket)
12. [Chat](#chat)
13. [Matchmaker](#matchmaker)
14. [Status & Presence](#status--presence)
15. [Party](#party)

---

## Client Setup

### `ClientFactory.createDefaultClient(params)`

Create a default REST client backed by the built-in HTTP transport.

```haxe
var params:ClientParameters = {
    serverKey: "defaultkey",
    host: "127.0.0.1",
    port: 7350,
    ssl: false,
    timeoutMs: 10000
};
var client = ClientFactory.createDefaultClient(params);
```

### `ClientFactory.createRestClient(params, httpTransport)`

Create a REST client with a custom HTTP transport. Pass `null` for the default transport.

### `ClientFactory.createDefaultHttpTransport()`

Create a standalone HTTP transport for use with `createRestClient`.

### `ClientParameters`

| Field | Type | Description |
|-------|------|-------------|
| `serverKey` | `String` | Nakama server key (default: `"defaultkey"`) |
| `host` | `String` | Server hostname or IP |
| `port` | `Int` | Server port (default: `7350`) |
| `ssl` | `Bool` | Use HTTPS if `true` |
| `timeoutMs` | `Int` | Request timeout in milliseconds (0 = no timeout) |

### `client.tick()`

Process the transport queue. Must be called regularly in your game loop.

### `client.disconnect()`

Cancel all pending requests and disconnect the realtime socket.

### `client.setErrorCallback(cb)`

Set a global error handler for all requests.

### `client.setUserData(data)` / `client.getUserData()`

Store and retrieve arbitrary user data associated with the client.

---

## Authentication

All authenticate functions share the following common parameters:

| Parameter | Type | Description |
|-----------|------|-------------|
| `create` | `Bool` | If `true`, create the account if it doesn't exist |
| `username` | `String` | Display name for new accounts |
| `vars` | `NStringMap` | Optional key-value pairs stored in the user's account |

### `authenticateDevice(id, username, create, vars, onSuccess, onError)`

Authenticate with a device ID.

```haxe
var session:SessionPtr = null;
var error:NError = null;

client.authenticateDevice("my-device-123", "PlayerOne", true, null,
    function(s) session = s,
    function(e) error = e
);
tick();
trace(session.getUserId());  // e.g. "d4c0b2a1-..."
```

### `authenticateEmail(email, password, username, create, vars, onSuccess, onError)`

Authenticate with an email and password.

```haxe
var session:SessionPtr = null;
var error:NError = null;

client.authenticateEmail("player@example.com", "secure123", "DocUser", true, null,
    function(s) session = s,
    function(e) error = e
);
tick();
trace(session.isCreated());  // true if just created
```

### `authenticateCustom(id, username, create, vars, onSuccess, onError)`

Authenticate with a custom ID (e.g., from your own auth system).

```haxe
var session:SessionPtr = null;

client.authenticateCustom("steam-76561198000000000", "SteamUser", true, null,
    function(s) session = s,
    function(e) {}
);
tick();
```

### `authenticateFacebook(token, username, create, importFriends, vars, onSuccess, onError)`

Authenticate with a Facebook OAuth access token.

### `authenticateGoogle(token, username, create, vars, onSuccess, onError)`

Authenticate with a Google OAuth access token.

### `authenticateGameCenter(playerId, bundleId, timestamp, salt, signature, publicKeyUrl, username, create, vars, onSuccess, onError)`

Authenticate with Apple Game Center credentials.

### `authenticateApple(token, username, create, vars, onSuccess, onError)`

Authenticate with Sign in with Apple token.

### `authenticateSteam(token, username, create, vars, onSuccess, onError)`

Authenticate with a Steam authentication token.

### Async variants (Promise)

Every authenticate function has an `Async` variant that returns a `Promise<SessionPtr>` instead of using callbacks:

```haxe
var session:SessionPtr = null;
var error:NError = null;

var promise = client.authenticateDeviceAsync("my-device", "AsyncUser", true, null);
promise.then(
    function(s) session = s,
    function(e) error = e
);
tick();
trace(session.getUsername());  // "AsyncUser"
```

### Link / Unlink

Link additional authentication methods to an existing account:

- `linkEmail(session, email, password, onSuccess, onError)`
- `linkDevice(session, id, onSuccess, onError)`
- `linkFacebook(session, token, importFriends, onSuccess, onError)`
- `linkGoogle(session, token, onSuccess, onError)`
- `linkGameCenter(session, playerId, bundleId, timestamp, salt, signature, publicKeyUrl, onSuccess, onError)`
- `linkApple(session, token, onSuccess, onError)`
- `linkSteam(session, token, onSuccess, onError)`
- `linkCustom(session, id, onSuccess, onError)`

Unlink:

- `unlinkEmail(session, email, password, onSuccess, onError)`
- `unlinkDevice(session, id, onSuccess, onError)`
- `unlinkFacebook(session, token, onSuccess, onError)`
- `unlinkGoogle(session, token, onSuccess, onError)`
- `unlinkGameCenter(session, playerId, bundleId, timestamp, salt, signature, publicKeyUrl, onSuccess, onError)`
- `unlinkApple(session, token, onSuccess, onError)`
- `unlinkSteam(session, token, onSuccess, onError)`
- `unlinkCustom(session, id, onSuccess, onError)`

All link/unlink functions have `Async` variants returning `Promise<Unit>`.

---

## Session Management

### `authenticateRefresh(session, vars, onSuccess, onError)`

Refresh an existing session to get a new auth token.

```haxe
var refreshed:SessionPtr = null;

client.authenticateRefresh(session, null,
    function(s) refreshed = s,
    function(e) {}
);
tick();
trace(refreshed.getAuthToken() != session.getAuthToken());  // true — token changed
```

### `sessionLogout(session, onSuccess, onError)`

Invalidate the session on the server.

```haxe
var loggedOut = false;

client.sessionLogout(session,
    function() loggedOut = true,
    function(e) {}
);
tick();
trace(loggedOut);  // true
```

### `SessionPtr` interface

| Method | Return | Description |
|--------|--------|-------------|
| `getAuthToken()` | `String` | JWT token for API requests |
| `getRefreshToken()` | `String` | Token used for session refresh |
| `isCreated()` | `Bool` | Whether this account was just created |
| `getUserId()` | `String` | The authenticated user's UUID |
| `getUsername()` | `String` | The authenticated user's display name |
| `isExpired()` | `Bool` | Whether the access token has expired |
| `isRefreshExpired()` | `Bool` | Whether the refresh token is expired, missing, or invalid |
| `getExpireTime()` | `NTimestamp` | Access token expiration as a Unix timestamp in milliseconds |
| `getVariables()` | `NStringMap` | Key-value pairs from the auth response |

---

## Account

### `getAccount(session, onSuccess, onError)`

Fetch the authenticated user's account details.

```haxe
var account:NAccount = null;

client.getAccount(session,
    function(a) account = a,
    function(e) {}
);
tick();
trace(account.user.username);
trace(account.user.id);
trace(account.email);
```

### `updateAccount(session, username, displayName, avatarUrl, langTag, location, timezone, onSuccess, onError)`

Update account fields. Pass `null` for fields you don't want to change.

```haxe
var updated = false;

client.updateAccount(session, null, "New Display Name", null, null, null, null,
    function() updated = true,
    function(e) {}
);
tick();
trace(updated);  // true
```

### `deleteAccount(session, onSuccess, onError)`

Permanently delete the authenticated user's account.

### Async variants

`getAccountAsync()`, `updateAccountAsync()`, `deleteAccountAsync()` return promises.

---

## Users

### `getUsers(session, ids, usernames, facebookIds, onSuccess, onError)`

Fetch user profiles by ID, username, or Facebook ID.

```haxe
var users:NUsers = null;

client.getUsers(session, [session.getUserId()], null, null,
    function(u) users = u,
    function(e) {}
);
tick();
trace(users.users.length);     // >= 1
trace(users.users[0].username);
```

`getUsersAsync()` returns `Promise<NUsers>`.

---

## Friends

### `addFriends(session, ids, usernames, onSuccess, onError)`

Send friend requests by user ID or username.

```haxe
var s1 = authDevice("friend1-");
var s2 = authDevice("friend2-");

var added = false;
client.addFriends(s1, [s2.getUserId()], null,
    function() added = true,
    function(e) {}
);
tick();
trace(added);  // true
```

### `listFriends(session, limit, state, cursor, onSuccess, onError)`

List the authenticated user's friends.

```haxe
var list:NFriendList = null;

client.listFriends(s, null, null, null,
    function(l) list = l,
    function(e) {}
);
tick();
trace(list.friends.length);
```

### `deleteFriends(session, ids, usernames, onSuccess, onError)`

Remove friends by user ID or username.

```haxe
var deleted = false;

client.deleteFriends(s1, [s2.getUserId()], null,
    function() deleted = true,
    function(e) {}
);
tick();
trace(deleted);  // true
```

### Other friend functions

- `blockFriends(session, ids, usernames, onSuccess, onError)` — Block users
- `deleteBlockedFriends(session, ids, usernames, onSuccess, onError)` — Unblock users

All friend functions have `Async` variants returning promises.

---

## Groups

### `createGroup(session, name, description, avatarUrl, langTag, open, maxCount, onSuccess, onError)`

Create a new group (clan/guild).

```haxe
var group:NGroup = null;

client.createGroup(s, "MyClan", "A test clan", null, null, true, 100,
    function(g) group = g,
    function(e) {}
);
tick();
trace(group.name);              // "MyClan"
trace(group.id.length > 0);     // true
```

### `listGroups(session, name, cursor, limit, onSuccess, onError)`

List groups by name filter.

```haxe
var list:NGroupList = null;

client.listGroups(s, "MyClan", null, null,
    function(l) list = l,
    function(e) {}
);
tick();
trace(list.groups.length);
```

### `deleteGroup(session, groupId, onSuccess, onError)`

Delete a group by ID.

```haxe
var deleted = false;

client.deleteGroup(s, group.id,
    function() deleted = true,
    function(e) {}
);
tick();
trace(deleted);  // true
```

### Group membership

- `joinGroup(session, groupId, onSuccess, onError)` — Join a group
- `leaveGroup(session, groupId, onSuccess, onError)` — Leave a group
- `addGroupUsers(session, groupId, userIds, onSuccess, onError)` — Add users to a group
- `kickGroupUsers(session, groupId, userIds, onSuccess, onError)` — Kick users from a group
- `promoteGroupUsers(session, groupId, userIds, onSuccess, onError)` — Promote users
- `demoteGroupUsers(session, groupId, userIds, onSuccess, onError)` — Demote users
- `listGroupUsers(session, groupId, state, limit, cursor, onSuccess, onError)` — List members
- `listUserGroups(session, userId, state, limit, cursor, onSuccess, onError)` — List a user's groups
- `updateGroup(session, groupId, name, description, avatarUrl, langTag, open, onSuccess, onError)` — Update group

All group functions have `Async` variants.

---

## Leaderboards

> **Server requirement:** Leaderboards must be configured in your Nakama runtime before use.
> If you get HTTP 404, add the leaderboard ID to your Nakama configuration.

### `writeLeaderboardRecord(session, leaderboardId, score, subscore, metadata, onSuccess, onError)`

Write a score to a leaderboard.

```haxe
var record:NLeaderboardRecord = null;

client.writeLeaderboardRecord(s, "global", 100, null, null,
    function(r) record = r,
    function(e) {}
);
tick();
trace(record.rank);  // The new rank for this score
```

### `listLeaderboardRecords(session, leaderboardId, ownerIds, limit, cursor, onSuccess, onError)`

Fetch leaderboard records.

```haxe
var list:NLeaderboardRecordList = null;

client.listLeaderboardRecords(s, "global", null, 10, null,
    function(l) list = l,
    function(e) {}
);
tick();
for (r in list.records) {
    trace('${r.username}: ${r.score}');
}
```

### `deleteLeaderboardRecord(session, leaderboardId, onSuccess, onError)`

Delete the authenticated user's score from a leaderboard.

### `listLeaderboardRecordsAroundOwner(session, leaderboardId, ownerId, limit, onSuccess, onError)`

Fetch leaderboard records around a specific owner.

### Tournaments

- `writeTournamentRecord(session, tournamentId, score, subscore, metadata, onSuccess, onError)`
- `listTournamentRecords(session, tournamentId, ownerIds, limit, cursor, onSuccess, onError)`
- `listTournamentRecordsAroundOwner(session, tournamentId, ownerId, limit, onSuccess, onError)`
- `joinTournament(session, tournamentId, onSuccess, onError)`

All leaderboard/tournament functions have `Async` variants.

---

## Storage

### `writeStorageObjects(session, objects, onSuccess, onError)`

Write one or more storage objects. Each object requires `collection`, `key`, `value` (JSON string), `version` (empty string for new objects), `permissionRead`, and `permissionWrite`.

```haxe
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
trace(acks != null);  // true
```

### `readStorageObjects(session, objectIds, onSuccess, onError)`

Read storage objects by collection, key, and owner.

```haxe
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
trace(objects.length);                       // >= 1
trace(objects[0].value);                     // '{"points": 500}'
```

### `deleteStorageObjects(session, objectIds, onSuccess, onError)`

Delete storage objects by ID.

### `listStorageObjects(session, collection, limit, cursor, onSuccess, onError)`

List storage objects in a collection belonging to the authenticated user.

### `listUsersStorageObjects(session, collection, userId, limit, cursor, onSuccess, onError)`

List storage objects in a collection belonging to a specific user.

All storage functions have `Async` variants.

### Storage permissions

| Constant | Meaning |
|----------|---------|
| `NO_READ` / `NO_WRITE` | No access |
| `OWNER_READ` / `OWNER_WRITE` | Only the owner |
| `PUBLIC_READ` / `PUBLIC_WRITE` | Anyone |

---

## RPC

### `rpc(session, id, payload, onSuccess, onError)`

Call a server-side RPC function by ID. The payload is a JSON string.

```haxe
var result:NRpc = null;
var error:NError = null;

client.rpc(s, "clientrpc.rpc_get", '{"key":"value"}',
    function(r) result = r,
    function(e) error = e
);
tick();
// RPC functions must be registered in your Nakama runtime.
// result contains {id, payload} if successful; otherwise check error.
trace(result != null ? result.payload : 'Error: ${error.message}');
```

`rpcAsync()` returns `Promise<NRpc>`.

### RPC over Socket

The realtime client also supports RPC via the socket connection (see Realtime Socket section).

---

## Realtime Socket

### `client.createRtClient()`

Create a realtime (WebSocket) client. The RtClient handles chat, matches, matchmaker, parties, status updates, and realtime RPC.

```haxe
var rt = client.createRtClient();

var connected = false;
var listener = new RtDefaultClientListener();
listener.connectCallback = function() { connected = true; };
rt.setListener(listener);
rt.connect(session, true);  // true = create status

// Wait for connection
var start = haxe.Timer.stamp();
while (!connected && haxe.Timer.stamp() - start < 10) {
    client.tick();
    Sys.sleep(0.05);
}
trace(connected);  // true

rt.disconnect();
```

### `client.createRtClientWithTransport(transport)`

Create a realtime client with a custom WebSocket transport.

### `RtClientPtr` methods

| Method | Description |
|--------|-------------|
| `connect(session, createStatus)` | Open WebSocket connection |
| `connectAsync(session, createStatus)` | Resolves when the WebSocket opens and rejects on handshake failure or early close |
| `disconnect()` | Close connection |
| `isConnected()` | Check connection state |
| `setListener(listener)` | Set event listener |
| `tick()` | Process incoming messages (auto-called by `client.tick()`) |

### `RtClientListenerInterface` — Event callbacks

Extend `RtDefaultClientListener` and override the callbacks you need:

| Callback | Description |
|----------|-------------|
| `onConnect()` | Socket connected |
| `onDisconnect(info)` | Socket disconnected; `info` contains `code`, `reason`, `remote` |
| `onError(err)` | Socket error |
| `onChannelMessage(msg)` | Chat message received |
| `onChannelPresence(event)` | Presence change in a chat channel |
| `onMatchData(data)` | Match data received |
| `onMatchPresence(event)` | Presence change in a match |
| `onMatchmakerMatched(matched)` | Matchmaker found a match |
| `onPartyData(data)` | Party data received |
| `onPartyPresence(event)` | Party presence change |
| `onPartyJoinRequest(request)` | Someone requested to join your party |
| `onPartyLeader(newLeader)` | Party leader changed |
| `onPartyClose(close)` | Party closed |
| `onPartyMatchmakerTicket(ticket)` | Party matchmaker ticket received |
| `onStatusPresence(event)` | Status presence change |
| `onStreamPresence(event)` | Stream presence change |
| `onStreamData(data)` | Stream data received |
| `onNotifications(notifications)` | Notifications received |
| `onChannelMessageAck(ack)` | Message delivery acknowledgment |

---

## Chat

### `joinChat(target, type, persistence, hidden, onSuccess, onError)`

Join a chat channel.

```haxe
var channel:NChannel = null;

rt.joinChat("docs-room", ROOM, true, false,
    function(ch) channel = ch,
    function(e) trace('Error: ${e.message}')
);
wait();
trace(channel.id);  // e.g. "2...docs-room"
```

Channel types: `ROOM` (persistent room), `DIRECT_MESSAGE`, `GROUP`.

### `writeChatMessage(channelId, content, onSuccess, onError)`

Send a chat message. The content must be a valid JSON string.

```haxe
var acked = false;

rt.writeChatMessage(channel.id, '{"text":"Hello from Haxe!"}',
    function(ack) acked = true,
    function(e) trace('Error: ${e.message}')
);
wait();
trace(acked);  // true
```

### `leaveChat(channelId, onSuccess, onError)`

Leave a chat channel.

```haxe
var left = false;

rt.leaveChat(channel.id,
    function() left = true,
    function(e) {}
);
wait();
trace(left);  // true
```

### `updateChat(channelId, persistence, hidden, onSuccess, onError)`

Update chat channel settings.

---

## Matchmaker

### `addMatchmaker(minCount, maxCount, query, stringProperties, numericProperties, countMultiple, onSuccess, onError)`

Enter the matchmaking queue.

```haxe
var ticket:NMatchmakerTicket = null;

rt.addMatchmaker(2, 4, "*", null, null, null,
    function(t) ticket = t,
    function(e) trace('Error: ${e.message}')
);
wait();
trace(ticket.ticket);  // Matchmaker ticket ID
```

### `removeMatchmaker(ticket, onSuccess, onError)`

Leave the matchmaking queue.

```haxe
var removed = false;

rt.removeMatchmaker(ticket.ticket,
    function() removed = true,
    function(e) {}
);
wait();
trace(removed);  // true
```

---

## Status & Presence

### `updateStatus(status, onSuccess, onError)`

Update the user's online status message.

```haxe
var updated = false;

rt.updateStatus("Playing Nakama docs!",
    function() updated = true,
    function(e) {}
);
wait();
trace(updated);  // true
```

### `followUsers(userIds, onSuccess, onError)`

Follow one or more users to receive their status updates.

```haxe
var otherUserId = "uuid-of-another-user";
var status:NStatus = null;

rt.followUsers([otherUserId],
    function(st) status = st,
    function(e) {}
);
wait();
trace(status != null);  // true
// Note: status.presences may be empty if the target user is offline
```

### `unfollowUsers(userIds, onSuccess, onError)`

Stop following users.

---

## Party

### `createParty(open, maxSize, onSuccess, onError)`

Create a new party.

```haxe
var party:NParty = null;

rt.createParty(true, 4,
    function(p) party = p,
    function(e) trace('Error: ${e.message}')
);
wait();
trace(party.party_id);  // Party UUID
trace(party.open);     // true
trace(party.maxSize);  // 4
```

### `closeParty(partyId, onSuccess, onError)`

Close a party.

```haxe
var closed = false;

rt.closeParty(party.party_id,
    function() closed = true,
    function(e) {}
);
wait();
trace(closed);  // true
```

### Other party functions

- `joinParty(partyId, onSuccess, onError)` — Join a party by ID
- `leaveParty(partyId, onSuccess, onError)` — Leave the current party
- `sendPartyData(partyId, opCode, data, onSuccess, onError)` — Send data to party members
- `acceptPartyMember(partyId, presence, onSuccess, onError)` — Accept a join request
- `removePartyMember(partyId, presence, onSuccess, onError)` — Kick a member
- `promotePartyMember(partyId, presence, onSuccess, onError)` — Promote a member to leader
- `listPartyJoinRequests(partyId, onSuccess, onError)` — List pending join requests

---

## Notifications

### `listNotifications(session, limit, cursor, onSuccess, onError)`

Fetch recent notifications.

### `deleteNotifications(session, ids, onSuccess, onError)`

Delete notifications by ID.

All notification functions have `Async` variants.

---

## Error Handling

### `NError`

| Field | Type | Description |
|-------|------|-------------|
| `message` | `String` | Human-readable error message |
| `code` | `ErrorCode` | Machine-readable error code |

### `ErrorCode` enum

| Value | HTTP Status | Meaning |
|-------|-------------|---------|
| `Unknown` | — | Unknown error |
| `NotFound` | 404 | Resource not found |
| `AlreadyExists` | 409 | Resource already exists |
| `InvalidArgument` | 400 | Invalid request |
| `Unauthenticated` | 401 | Invalid or expired token |
| `PermissionDenied` | 403 | Insufficient permissions |
| `ConnectionError` | 500/502/503 | Server or network error |
| `CancelledByUser` | — | Operation cancelled by user |

### `RtError` (realtime)

```haxe
var rtError:NRtError = {
    code: DISCONNECTED,
    message: "Transport closed",
    context: []
};
```

### `RtErrorCode` enum

`UNKNOWN`, `CONNECT_ERROR`, `TRANSPORT_ERROR`, `DISCONNECTED`, `RUNTIME_EXCEPTION`, `UNRECOGNIZED_PAYLOAD`, `MISSING_PAYLOAD`, `BAD_INPUT`, `MATCH_NOT_FOUND`, `MATCH_JOIN_REJECTED`, `RUNTIME_FUNCTION_NOT_FOUND`, `RUNTIME_FUNCTION_EXCEPTION`, `REJECTED_BY_GROUP`

---

## Utility Types

### `Promise<T>`

```haxe
var promise:Promise<SessionPtr> = client.authenticateDeviceAsync(...);
promise.then(
    function(session) { /* success */ },
    function(error) { /* failure */ }
);
```

### `Unit`

Used as `Promise<Unit>` for operations that return no meaningful value.

### `Utils.getUnixTimestampMs()`

Returns current UNIX time in milliseconds.

### `Logger`

```haxe
Logger.initWithConsoleSink(Info);
Logger.info("Connected to Nakama");
Logger.warn("Session expiring soon");
Logger.error("Request failed");
```

Log levels: `Debug`, `Info`, `Warn`, `Error`, `Fatal`.

---

## Build Configuration

**haxelib.json:**

```json
{
    "name": "nakama",
    "version": "2.9.0",
    "classPath": "src/",
    "contributors": ["NakamaHaxe"],
    "releasenote": "Nakama Haxe client SDK",
    "license": "MIT"
}
```

**build.hxml** (library):

```
-cp src
--hl bin/nakama.hl
-main nakama.Nakama
```

**Your project:**
```
-cp src
-lib nakama
--hl bin/game.hl
-main Main
```

---

## Target Support

| Target | Support |
|--------|---------|
| HashLink (HL) | Fully supported |
| C++ | Supported (sys target) |
| JavaScript | Limited (requires `hxnodejs` or browser fetch adapter) |
| Flash | Not supported |
| Neko | Deprecated |

---

## Helper Pattern

For managing tick-based async code, use a helper:

```haxe
static function tickClient(client:ClientPtr, timeoutS:Float = 5.0):Void {
    var start = haxe.Timer.stamp();
    while (haxe.Timer.stamp() - start < timeoutS) {
        client.tick();
        Sys.sleep(0.02);
    }
}
```

## Run Verification Example

This project includes `test/DocExamples.hx`, in which all example code can be compiled and run on a local Nakama server.

Build and run:

```bash
haxe build-doc.hxml
hl bin/doc.hl
```

Expected output:

```
=== Doc Examples Verification ===
[OK] createDefaultClient returns non-null
[OK] device auth succeeds / session returned / userId not empty
[OK] email auth succeeds / account created
[OK] custom auth succeeds
[OK] async auth succeeds / session from promise
[OK] initial auth ok / refresh ok / token changed
[OK] logout completed
[OK] account fetched / username matches
[OK] account updated
[OK] users fetched / at least one user
[OK] both auth'd / friend added / friend list fetched / friend deleted
[OK] auth'd / group created / group name ok / groups listed / group deleted
[SKIP] Leaderboard "global" not configured on server
[OK] auth'd / storage written / storage read / has objects
[OK] auth'd / rpc call completed
[OK] auth'd / socket connected
[OK] auth'd / connected / channel joined / message sent / channel left
[OK] auth'd / connected / ticket received / removed from queue
[OK] auth'd / connected / status updated / followed user
[OK] auth'd / connected / party created / party has id / party closed
=== Doc Examples: 54/54 verified ===
```
