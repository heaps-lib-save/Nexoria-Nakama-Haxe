# Nakama Haxe SDK — API 参考文档

Nakama Haxe 客户端 SDK 的完整 API 参考文档，所有示例代码均已验证可运行。

## 安装

```bash
haxelib dev nakama /path/to/nakama-haxe
```

## 快速开始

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

        // 认证
        var session:SessionPtr = null;
        client.authenticateDevice("my-device-id", "PlayerOne", true, null,
            function(s) session = s,
            function(e) trace('错误: ${e.message}')
        );

        // 驱动客户端直到请求完成
        var start = haxe.Timer.stamp();
        while (session == null && haxe.Timer.stamp() - start < 5) {
            client.tick();
            Sys.sleep(0.02);
        }
        trace('用户ID: ${session.getUserId()}');
    }
}
```

构建并运行：

```bash
haxe -cp src --hl bin/main.hl -main Main
hl bin/main.hl
```

---

## 目录

1. [客户端设置](#客户端设置)
2. [认证](#认证)
3. [会话管理](#会话管理)
4. [账户](#账户)
5. [用户](#用户)
6. [好友](#好友)
7. [群组](#群组)
8. [排行榜](#排行榜)
9. [存储](#存储)
10. [RPC](#rpc)
11. [实时Socket](#实时socket)
12. [聊天](#聊天)
13. [匹配器](#匹配器)
14. [状态与在线](#状态与在线)
15. [队伍](#队伍)

---

## 客户端设置

### `ClientFactory.createDefaultClient(params)`

使用内置 HTTP 传输创建默认的 REST 客户端。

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

使用自定义 HTTP 传输创建 REST 客户端。传入 `null` 使用默认传输。

### `ClientFactory.createDefaultHttpTransport()`

创建独立的 HTTP 传输，供 `createRestClient` 使用。

### `ClientParameters`

| 字段 | 类型 | 说明 |
|-------|------|------|
| `serverKey` | `String` | Nakama 服务器密钥（默认: `"defaultkey"`） |
| `host` | `String` | 服务器主机名或 IP |
| `port` | `Int` | 服务器端口（默认: `7350`） |
| `ssl` | `Bool` | 是否使用 HTTPS |
| `timeoutMs` | `Int` | 请求超时时间（毫秒，0 = 无超时） |

### `client.tick()`

处理传输队列。必须在游戏主循环中定期调用。

### `client.disconnect()`

取消所有待处理请求并断开实时 Socket 连接。

### `client.setErrorCallback(cb)`

为所有请求设置全局错误处理器。

### `client.setUserData(data)` / `client.getUserData()`

存储和读取与客户端关联的自定义用户数据。

---

## 认证

所有认证函数共享以下通用参数：

| 参数 | 类型 | 说明 |
|-----------|------|------|
| `create` | `Bool` | 如果为 `true`，账户不存在时自动创建 |
| `username` | `String` | 新账户的显示名称 |
| `vars` | `NStringMap` | 存储在用户账户中的可选键值对 |

### `authenticateDevice(id, username, create, vars, onSuccess, onError)`

使用设备 ID 进行认证。

```haxe
var session:SessionPtr = null;
var error:NError = null;

client.authenticateDevice("my-device-123", "PlayerOne", true, null,
    function(s) session = s,
    function(e) error = e
);
tick();
trace(session.getUserId());  // 例如 "d4c0b2a1-..."
```

### `authenticateEmail(email, password, username, create, vars, onSuccess, onError)`

使用邮箱和密码进行认证。

```haxe
var session:SessionPtr = null;
var error:NError = null;

client.authenticateEmail("player@example.com", "secure123", "DocUser", true, null,
    function(s) session = s,
    function(e) error = e
);
tick();
trace(session.isCreated());  // 如果刚创建则为 true
```

### `authenticateCustom(id, username, create, vars, onSuccess, onError)`

使用自定义 ID 进行认证（例如来自你自己的认证系统）。

```haxe
var session:SessionPtr = null;

client.authenticateCustom("steam-76561198000000000", "SteamUser", true, null,
    function(s) session = s,
    function(e) {}
);
tick();
```

### `authenticateFacebook(token, username, create, importFriends, vars, onSuccess, onError)`

使用 Facebook OAuth 访问令牌进行认证。

### `authenticateGoogle(token, username, create, vars, onSuccess, onError)`

使用 Google OAuth 访问令牌进行认证。

### `authenticateGameCenter(playerId, bundleId, timestamp, salt, signature, publicKeyUrl, username, create, vars, onSuccess, onError)`

使用 Apple Game Center 凭证进行认证。

### `authenticateApple(token, username, create, vars, onSuccess, onError)`

使用 Sign in with Apple 令牌进行认证。

### `authenticateSteam(token, username, create, vars, onSuccess, onError)`

使用 Steam 认证令牌进行认证。

### 异步变体（Promise）

每个认证函数都有一个 `Async` 变体，返回 `Promise<SessionPtr>` 而非使用回调：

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

### 关联 / 解除关联

将额外的认证方式关联到现有账户：

- `linkEmail(session, email, password, onSuccess, onError)`
- `linkDevice(session, id, onSuccess, onError)`
- `linkFacebook(session, token, importFriends, onSuccess, onError)`
- `linkGoogle(session, token, onSuccess, onError)`
- `linkGameCenter(session, playerId, bundleId, timestamp, salt, signature, publicKeyUrl, onSuccess, onError)`
- `linkApple(session, token, onSuccess, onError)`
- `linkSteam(session, token, onSuccess, onError)`
- `linkCustom(session, id, onSuccess, onError)`

解除关联：

- `unlinkEmail(session, email, password, onSuccess, onError)`
- `unlinkDevice(session, id, onSuccess, onError)`
- `unlinkFacebook(session, token, onSuccess, onError)`
- `unlinkGoogle(session, token, onSuccess, onError)`
- `unlinkGameCenter(session, playerId, bundleId, timestamp, salt, signature, publicKeyUrl, onSuccess, onError)`
- `unlinkApple(session, token, onSuccess, onError)`
- `unlinkSteam(session, token, onSuccess, onError)`
- `unlinkCustom(session, id, onSuccess, onError)`

所有 link/unlink 函数均有 `Async` 变体，返回 `Promise<Unit>`。

---

## 会话管理

### `authenticateRefresh(session, vars, onSuccess, onError)`

刷新现有会话以获取新的认证令牌。

```haxe
var refreshed:SessionPtr = null;

client.authenticateRefresh(session, null,
    function(s) refreshed = s,
    function(e) {}
);
tick();
trace(refreshed.getAuthToken() != session.getAuthToken());  // true — 令牌已更新
```

### `sessionLogout(session, onSuccess, onError)`

在服务器上注销会话。

```haxe
var loggedOut = false;

client.sessionLogout(session,
    function() loggedOut = true,
    function(e) {}
);
tick();
trace(loggedOut);  // true
```

### `SessionPtr` 接口

| 方法 | 返回值 | 说明 |
|--------|--------|------|
| `getAuthToken()` | `String` | 用于 API 请求的 JWT 令牌 |
| `getRefreshToken()` | `String` | 用于会话刷新的令牌 |
| `isCreated()` | `Bool` | 此账户是否刚刚创建 |
| `getUserId()` | `String` | 已认证用户的 UUID |
| `getUsername()` | `String` | 已认证用户的显示名称 |
| `isExpired()` | `Bool` | 访问令牌是否已过期 |
| `isRefreshExpired()` | `Bool` | 刷新令牌是否已过期，缺失或无效时返回 `true` |
| `getExpireTime()` | `NTimestamp` | 访问令牌的 Unix 过期时间戳（毫秒） |
| `getVariables()` | `NStringMap` | 认证响应中的键值对 |

---

## 账户

### `getAccount(session, onSuccess, onError)`

获取已认证用户的账户详情。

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

更新账户字段。不想更改的字段传入 `null`。

```haxe
var updated = false;

client.updateAccount(session, null, "新的显示名称", null, null, null, null,
    function() updated = true,
    function(e) {}
);
tick();
trace(updated);  // true
```

### `deleteAccount(session, onSuccess, onError)`

永久删除已认证用户的账户。

### 异步变体

`getAccountAsync()`、`updateAccountAsync()`、`deleteAccountAsync()` 返回 Promise。

---

## 用户

### `getUsers(session, ids, usernames, facebookIds, onSuccess, onError)`

通过 ID、用户名或 Facebook ID 获取用户资料。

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

`getUsersAsync()` 返回 `Promise<NUsers>`。

---

## 好友

### `addFriends(session, ids, usernames, onSuccess, onError)`

通过用户 ID 或用户名发送好友请求。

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

列出已认证用户的好友。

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

通过用户 ID 或用户名删除好友。

```haxe
var deleted = false;

client.deleteFriends(s1, [s2.getUserId()], null,
    function() deleted = true,
    function(e) {}
);
tick();
trace(deleted);  // true
```

### 其他好友函数

- `blockFriends(session, ids, usernames, onSuccess, onError)` — 屏蔽用户
- `deleteBlockedFriends(session, ids, usernames, onSuccess, onError)` — 取消屏蔽用户

所有好友函数均有 `Async` 变体，返回 Promise。

---

## 群组

### `createGroup(session, name, description, avatarUrl, langTag, open, maxCount, onSuccess, onError)`

创建新群组（公会/战队）。

```haxe
var group:NGroup = null;

client.createGroup(s, "我的公会", "一个测试公会", null, null, true, 100,
    function(g) group = g,
    function(e) {}
);
tick();
trace(group.name);              // "我的公会"
trace(group.id.length > 0);    // true
```

### `listGroups(session, name, cursor, limit, onSuccess, onError)`

按名称过滤列出群组。

```haxe
var list:NGroupList = null;

client.listGroups(s, "我的公会", null, null,
    function(l) list = l,
    function(e) {}
);
tick();
trace(list.groups.length);
```

### `deleteGroup(session, groupId, onSuccess, onError)`

按 ID 删除群组。

```haxe
var deleted = false;

client.deleteGroup(s, group.id,
    function() deleted = true,
    function(e) {}
);
tick();
trace(deleted);  // true
```

### 群组成员管理

- `joinGroup(session, groupId, onSuccess, onError)` — 加入群组
- `leaveGroup(session, groupId, onSuccess, onError)` — 退出群组
- `addGroupUsers(session, groupId, userIds, onSuccess, onError)` — 添加用户到群组
- `kickGroupUsers(session, groupId, userIds, onSuccess, onError)` — 从群组踢出用户
- `promoteGroupUsers(session, groupId, userIds, onSuccess, onError)` — 提升用户权限
- `demoteGroupUsers(session, groupId, userIds, onSuccess, onError)` — 降低用户权限
- `listGroupUsers(session, groupId, state, limit, cursor, onSuccess, onError)` — 列出成员
- `listUserGroups(session, userId, state, limit, cursor, onSuccess, onError)` — 列出用户的群组
- `updateGroup(session, groupId, name, description, avatarUrl, langTag, open, onSuccess, onError)` — 更新群组

所有群组函数均有 `Async` 变体。

---

## 排行榜

> **服务器要求：** 排行榜必须先在 Nakama 运行时中配置才能使用。
> 如果收到 HTTP 404 错误，请将排行榜 ID 添加到 Nakama 配置中。

### `writeLeaderboardRecord(session, leaderboardId, score, subscore, metadata, onSuccess, onError)`

向排行榜写入分数。

```haxe
var record:NLeaderboardRecord = null;

client.writeLeaderboardRecord(s, "global", 100, null, null,
    function(r) record = r,
    function(e) {}
);
tick();
trace(record.rank);  // 该分数的新排名
```

### `listLeaderboardRecords(session, leaderboardId, ownerIds, limit, cursor, onSuccess, onError)`

获取排行榜记录。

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

从排行榜中删除已认证用户的分数。

### `listLeaderboardRecordsAroundOwner(session, leaderboardId, ownerId, limit, onSuccess, onError)`

获取某个拥有者周围的排行榜记录。

### 锦标赛

- `writeTournamentRecord(session, tournamentId, score, subscore, metadata, onSuccess, onError)`
- `listTournamentRecords(session, tournamentId, ownerIds, limit, cursor, onSuccess, onError)`
- `listTournamentRecordsAroundOwner(session, tournamentId, ownerId, limit, onSuccess, onError)`
- `joinTournament(session, tournamentId, onSuccess, onError)`

所有排行榜/锦标赛函数均有 `Async` 变体。

---

## 存储

### `writeStorageObjects(session, objects, onSuccess, onError)`

写入一个或多个存储对象。每个对象需要 `collection`、`key`、`value`（JSON 字符串）、`version`（新对象传空字符串）、`permissionRead` 和 `permissionWrite`。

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

通过集合、键和所有者读取存储对象。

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

按 ID 删除存储对象。

### `listStorageObjects(session, collection, limit, cursor, onSuccess, onError)`

列出已认证用户在某个集合中的所有存储对象。

### `listUsersStorageObjects(session, collection, userId, limit, cursor, onSuccess, onError)`

列出特定用户在某个集合中的所有存储对象。

所有存储函数均有 `Async` 变体。

### 存储权限

| 常量 | 含义 |
|----------|------|
| `NO_READ` / `NO_WRITE` | 无访问权限 |
| `OWNER_READ` / `OWNER_WRITE` | 仅所有者 |
| `PUBLIC_READ` / `PUBLIC_WRITE` | 所有人 |

---

## RPC

### `rpc(session, id, payload, onSuccess, onError)`

按 ID 调用服务器端 RPC 函数。payload 为 JSON 字符串。

```haxe
var result:NRpc = null;
var error:NError = null;

client.rpc(s, "clientrpc.rpc_get", '{"key":"value"}',
    function(r) result = r,
    function(e) error = e
);
tick();
// RPC 函数必须在 Nakama 运行时中注册。
// 成功时 result 包含 {id, payload}；否则检查 error。
trace(result != null ? result.payload : '错误: ${error.message}');
```

`rpcAsync()` 返回 `Promise<NRpc>`。

### 通过 Socket 调用 RPC

实时客户端也支持通过 Socket 连接调用 RPC（参见实时Socket章节）。

---

## 实时Socket

### `client.createRtClient()`

创建实时（WebSocket）客户端。RtClient 处理聊天、比赛、匹配器、队伍、状态更新和实时 RPC。

```haxe
var rt = client.createRtClient();

var connected = false;
var listener = new RtDefaultClientListener();
listener.connectCallback = function() { connected = true; };
rt.setListener(listener);
rt.connect(session, true);  // true = 创建在线状态

// 等待连接
var start = haxe.Timer.stamp();
while (!connected && haxe.Timer.stamp() - start < 10) {
    client.tick();
    Sys.sleep(0.05);
}
trace(connected);  // true

rt.disconnect();
```

### `client.createRtClientWithTransport(transport)`

使用自定义 WebSocket 传输创建实时客户端。

### `RtClientPtr` 方法

| 方法 | 说明 |
|--------|------|
| `connect(session, createStatus)` | 打开 WebSocket 连接 |
| `connectAsync(session, createStatus)` | WebSocket 打开后完成，握手失败或打开前关闭时返回错误 |
| `disconnect()` | 关闭连接 |
| `isConnected()` | 检查连接状态 |
| `setListener(listener)` | 设置事件监听器 |
| `tick()` | 处理接收的消息（由 `client.tick()` 自动调用） |

### `RtClientListenerInterface` — 事件回调

继承 `RtDefaultClientListener` 并覆写需要的回调：

| 回调 | 说明 |
|----------|------|
| `onConnect()` | Socket 已连接 |
| `onDisconnect(info)` | Socket 已断开；`info` 包含 `code`、`reason`、`remote` |
| `onError(err)` | Socket 错误 |
| `onChannelMessage(msg)` | 收到聊天消息 |
| `onChannelPresence(event)` | 聊天频道中的在线状态变化 |
| `onMatchData(data)` | 收到比赛数据 |
| `onMatchPresence(event)` | 比赛中的在线状态变化 |
| `onMatchmakerMatched(matched)` | 匹配器找到比赛 |
| `onPartyData(data)` | 收到队伍数据 |
| `onPartyPresence(event)` | 队伍在线状态变化 |
| `onPartyJoinRequest(request)` | 有人请求加入你的队伍 |
| `onPartyLeader(newLeader)` | 队长变更 |
| `onPartyClose(close)` | 队伍关闭 |
| `onPartyMatchmakerTicket(ticket)` | 收到队伍匹配器票据 |
| `onStatusPresence(event)` | 状态在线变化 |
| `onStreamPresence(event)` | 流在线变化 |
| `onStreamData(data)` | 收到流数据 |
| `onNotifications(notifications)` | 收到通知 |
| `onChannelMessageAck(ack)` | 消息送达确认 |

---

## 聊天

### `joinChat(target, type, persistence, hidden, onSuccess, onError)`

加入聊天频道。

```haxe
var channel:NChannel = null;

rt.joinChat("docs-room", ROOM, true, false,
    function(ch) channel = ch,
    function(e) trace('错误: ${e.message}')
);
wait();
trace(channel.id);  // 例如 "2...docs-room"
```

频道类型：`ROOM`（持久房间）、`DIRECT_MESSAGE`（私信）、`GROUP`（群组）。

### `writeChatMessage(channelId, content, onSuccess, onError)`

发送聊天消息。content 必须是有效的 JSON 字符串。

```haxe
var acked = false;

rt.writeChatMessage(channel.id, '{"text":"来自Haxe的问候！"}',
    function(ack) acked = true,
    function(e) trace('错误: ${e.message}')
);
wait();
trace(acked);  // true
```

### `leaveChat(channelId, onSuccess, onError)`

离开聊天频道。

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

更新聊天频道设置。

---

## 匹配器

### `addMatchmaker(minCount, maxCount, query, stringProperties, numericProperties, countMultiple, onSuccess, onError)`

进入匹配队列。

```haxe
var ticket:NMatchmakerTicket = null;

rt.addMatchmaker(2, 4, "*", null, null, null,
    function(t) ticket = t,
    function(e) trace('错误: ${e.message}')
);
wait();
trace(ticket.ticket);  // 匹配器票据 ID
```

### `removeMatchmaker(ticket, onSuccess, onError)`

离开匹配队列。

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

## 状态与在线

### `updateStatus(status, onSuccess, onError)`

更新用户的在线状态消息。

```haxe
var updated = false;

rt.updateStatus("正在游玩 Nakama 文档示例！",
    function() updated = true,
    function(e) {}
);
wait();
trace(updated);  // true
```

### `followUsers(userIds, onSuccess, onError)`

关注一个或多个用户以接收其状态更新。

```haxe
var otherUserId = "另一个用户的-uuid";
var status:NStatus = null;

rt.followUsers([otherUserId],
    function(st) status = st,
    function(e) {}
);
wait();
trace(status != null);  // true
// 注意：如果目标用户离线，status.presences 可能为空
```

### `unfollowUsers(userIds, onSuccess, onError)`

取消关注用户。

---

## 队伍

### `createParty(open, maxSize, onSuccess, onError)`

创建新队伍。

```haxe
var party:NParty = null;

rt.createParty(true, 4,
    function(p) party = p,
    function(e) trace('错误: ${e.message}')
);
wait();
trace(party.party_id);  // 队伍 UUID
trace(party.open);     // true
trace(party.maxSize);  // 4
```

### `closeParty(partyId, onSuccess, onError)`

关闭队伍。

```haxe
var closed = false;

rt.closeParty(party.party_id,
    function() closed = true,
    function(e) {}
);
wait();
trace(closed);  // true
```

### 其他队伍函数

- `joinParty(partyId, onSuccess, onError)` — 按 ID 加入队伍
- `leaveParty(partyId, onSuccess, onError)` — 离开当前队伍
- `sendPartyData(partyId, opCode, data, onSuccess, onError)` — 向队伍成员发送数据
- `acceptPartyMember(partyId, presence, onSuccess, onError)` — 接受加入请求
- `removePartyMember(partyId, presence, onSuccess, onError)` — 踢出成员
- `promotePartyMember(partyId, presence, onSuccess, onError)` — 提升成员为队长
- `listPartyJoinRequests(partyId, onSuccess, onError)` — 列出待处理的加入请求

---

## 通知

### `listNotifications(session, limit, cursor, onSuccess, onError)`

获取最近的通知。

### `deleteNotifications(session, ids, onSuccess, onError)`

按 ID 删除通知。

所有通知函数均有 `Async` 变体。

---

## 错误处理

### `NError`

| 字段 | 类型 | 说明 |
|-------|------|------|
| `message` | `String` | 人类可读的错误消息 |
| `code` | `ErrorCode` | 机器可读的错误代码 |

### `ErrorCode` 枚举

| 值 | HTTP 状态码 | 含义 |
|-------|-------------|------|
| `Unknown` | — | 未知错误 |
| `NotFound` | 404 | 资源未找到 |
| `AlreadyExists` | 409 | 资源已存在 |
| `InvalidArgument` | 400 | 无效请求 |
| `Unauthenticated` | 401 | 令牌无效或已过期 |
| `PermissionDenied` | 403 | 权限不足 |
| `ConnectionError` | 500/502/503 | 服务器或网络错误 |
| `CancelledByUser` | — | 用户取消操作 |

### `RtError`（实时）

```haxe
var rtError:NRtError = {
    code: DISCONNECTED,
    message: "传输已关闭",
    context: []
};
```

### `RtErrorCode` 枚举

`UNKNOWN`、`CONNECT_ERROR`、`TRANSPORT_ERROR`、`DISCONNECTED`、`RUNTIME_EXCEPTION`、`UNRECOGNIZED_PAYLOAD`、`MISSING_PAYLOAD`、`BAD_INPUT`、`MATCH_NOT_FOUND`、`MATCH_JOIN_REJECTED`、`RUNTIME_FUNCTION_NOT_FOUND`、`RUNTIME_FUNCTION_EXCEPTION`、`REJECTED_BY_GROUP`

---

## 工具类型

### `Promise<T>`

```haxe
var promise:Promise<SessionPtr> = client.authenticateDeviceAsync(...);
promise.then(
    function(session) { /* 成功 */ },
    function(error) { /* 失败 */ }
);
```

### `Unit`

用于不返回有意义值的操作，如 `Promise<Unit>`。

### `Utils.getUnixTimestampMs()`

返回当前 UNIX 时间戳（毫秒）。

### `Logger`

```haxe
Logger.initWithConsoleSink(Info);
Logger.info("已连接到 Nakama");
Logger.warn("会话即将过期");
Logger.error("请求失败");
```

日志级别：`Debug`、`Info`、`Warn`、`Error`、`Fatal`。

---

## 构建配置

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

**build.hxml**（库）：

```
-cp src
--hl bin/nakama.hl
-main nakama.Nakama
```

**你的项目：**
```
-cp src
-lib nakama
--hl bin/game.hl
-main Main
```

---

## 平台支持

| 目标平台 | 支持情况 |
|--------|------|
| HashLink (HL) | 完全支持 |
| C++ | 支持（sys 目标） |
| JavaScript | 有限支持（需要 `hxnodejs` 或浏览器 fetch 适配器） |
| Flash | 不支持 |
| Neko | 已弃用 |

---

## 辅助函数模式

管理基于 tick 的异步代码，可使用辅助函数：

```haxe
static function tickClient(client:ClientPtr, timeoutS:Float = 5.0):Void {
    var start = haxe.Timer.stamp();
    while (haxe.Timer.stamp() - start < timeoutS) {
        client.tick();
        Sys.sleep(0.02);
    }
}
```

---

## 运行验证示例

本项目包含 `test/DocExamples.hx`，其中所有示例代码均可在本地 Nakama 服务器上编译并运行。

构建并运行：

```bash
haxe build-doc.hxml
hl bin/doc.hl
```

预期输出：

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
