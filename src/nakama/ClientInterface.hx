package nakama;

import nakama.data.*;
import nakama.transport.*;
import nakama.realtime.*;
import nakama.Unit;

/**
 * Error callback type for REST API calls.
 * REST API 调用的错误回调类型。
 */
typedef ErrorCallback = NError->Void;

/**
 * REST API client interface for Nakama server.
 * Provides callback and Promise-based async variants for every operation.
 *
 * Nakama 服务端 REST API 客户端接口。
 * 每个操作都提供 callback 和 Promise 两种异步方式。
 */
interface ClientInterface {
    // ===== Configuration / 配置 =====

    /** Set a global error handler for all requests. / 设置全局错误处理器。 */
    function setErrorCallback(errorCallback:ErrorCallback):Void;
    /** Attach arbitrary user data to the client. / 在客户端上附加自定义用户数据。 */
    function setUserData(userData:Dynamic):Void;
    /** Get the user data attached to this client. / 获取附加到此客户端的用户数据。 */
    function getUserData():Dynamic;
    /** Disconnect and clean up all pending requests. / 断开连接并清理所有待处理请求。 */
    function disconnect():Void;
    /** Process pending requests. Call this every frame. / 处理待处理请求。每帧调用。 */
    function tick():Void;

    // ===== Realtime Client Factory / 实时客户端工厂 =====

    /** Create a real-time WebSocket client. / 创建实时 WebSocket 客户端。 */
    function createRtClient():RtClientPtr;
    /** Create a real-time client with a custom transport. / 使用自定义传输层创建实时客户端。 */
    function createRtClientWithTransport(transport:RtTransportPtr):RtClientPtr;

    // ===== Authentication (callback) / 认证 (callback) =====

    /** Authenticate with a device ID. / 使用设备 ID 认证。 */
    function authenticateDevice(id:String, username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with email + password. / 使用邮箱 + 密码认证。 */
    function authenticateEmail(email:String, password:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with a Facebook token. / 使用 Facebook token 认证。 */
    function authenticateFacebook(accessToken:String, ?username:String, ?create:Bool, ?importFriends:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with a Google token. / 使用 Google token 认证。 */
    function authenticateGoogle(accessToken:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with Apple Game Center. / 使用 Apple Game Center 认证。 */
    function authenticateGameCenter(playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with an Apple token (Sign in with Apple). / 使用 Apple token (Sign in with Apple) 认证。 */
    function authenticateApple(token:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with a custom ID. / 使用自定义 ID 认证。 */
    function authenticateCustom(id:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Authenticate with a Steam token. / 使用 Steam token 认证。 */
    function authenticateSteam(token:String, ?username:String, ?create:Bool, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Refresh an existing session to get new tokens. / 刷新现有会话以获取新 token。 */
    function authenticateRefresh(session:SessionPtr, ?vars:NStringMap, ?successCallback:SessionPtr->Void, ?errorCallback:ErrorCallback):Void;
    /** Log out and invalidate the current session. / 登出并使当前会话失效。 */
    function sessionLogout(session:SessionPtr, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;

    // ===== Authentication (async) / 认证 (异步) =====

    /** Authenticate with a device ID (Promise). / 使用设备 ID 认证 (Promise)。 */
    function authenticateDeviceAsync(id:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with email + password (Promise). / 使用邮箱 + 密码认证 (Promise)。 */
    function authenticateEmailAsync(email:String, password:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with a Facebook token (Promise). / 使用 Facebook token 认证 (Promise)。 */
    function authenticateFacebookAsync(accessToken:String, ?username:String, ?create:Bool, ?importFriends:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with a Google token (Promise). / 使用 Google token 认证 (Promise)。 */
    function authenticateGoogleAsync(accessToken:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with Apple Game Center (Promise). / 使用 Apple Game Center 认证 (Promise)。 */
    function authenticateGameCenterAsync(playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with an Apple token (Promise). / 使用 Apple token 认证 (Promise)。 */
    function authenticateAppleAsync(token:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with a custom ID (Promise). / 使用自定义 ID 认证 (Promise)。 */
    function authenticateCustomAsync(id:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Authenticate with a Steam token (Promise). / 使用 Steam token 认证 (Promise)。 */
    function authenticateSteamAsync(token:String, ?username:String, ?create:Bool, ?vars:NStringMap):Promise<SessionPtr>;
    /** Refresh an existing session (Promise). / 刷新现有会话 (Promise)。 */
    function authenticateRefreshAsync(session:SessionPtr, ?vars:NStringMap):Promise<SessionPtr>;
    /** Log out the current session (Promise). / 登出当前会话 (Promise)。 */
    function sessionLogoutAsync(session:SessionPtr):Promise<Unit>;

    // ===== Linking (callback) / 关联账号 (callback) =====

    /** Link a Facebook account to the current session. / 将 Facebook 账号关联到当前会话。 */
    function linkFacebook(session:SessionPtr, accessToken:String, ?importFriends:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link an email + password to the current session. / 将邮箱 + 密码关联到当前会话。 */
    function linkEmail(session:SessionPtr, email:String, password:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link a device ID to the current session. / 将设备 ID 关联到当前会话。 */
    function linkDevice(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link a Google account to the current session. / 将 Google 账号关联到当前会话。 */
    function linkGoogle(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link Apple Game Center to the current session. / 将 Apple Game Center 关联到当前会话。 */
    function linkGameCenter(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link an Apple account to the current session. / 将 Apple 账号关联到当前会话。 */
    function linkApple(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link a Steam account to the current session. / 将 Steam 账号关联到当前会话。 */
    function linkSteam(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Link a custom ID to the current session. / 将自定义 ID 关联到当前会话。 */
    function linkCustom(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink a Facebook account from the current session. / 从当前会话解除关联 Facebook 账号。 */
    function unlinkFacebook(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink an email from the current session. / 从当前会话解除关联邮箱。 */
    function unlinkEmail(session:SessionPtr, email:String, password:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink a device ID from the current session. / 从当前会话解除关联设备 ID。 */
    function unlinkDevice(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink a Google account from the current session. / 从当前会话解除关联 Google 账号。 */
    function unlinkGoogle(session:SessionPtr, accessToken:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink Apple Game Center from the current session. / 从当前会话解除关联 Game Center。 */
    function unlinkGameCenter(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink an Apple account from the current session. / 从当前会话解除关联 Apple 账号。 */
    function unlinkApple(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink a Steam account from the current session. / 从当前会话解除关联 Steam 账号。 */
    function unlinkSteam(session:SessionPtr, token:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Unlink a custom ID from the current session. / 从当前会话解除关联自定义 ID。 */
    function unlinkCustom(session:SessionPtr, id:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Import Facebook friends into the social graph. / 将 Facebook 好友导入社交图谱。 */
    function importFacebookFriends(session:SessionPtr, token:String, ?reset:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;

    // ===== Linking (async) / 关联账号 (异步) =====

    function linkFacebookAsync(session:SessionPtr, accessToken:String, ?importFriends:Bool):Promise<Unit>;
    function linkEmailAsync(session:SessionPtr, email:String, password:String):Promise<Unit>;
    function linkDeviceAsync(session:SessionPtr, id:String):Promise<Unit>;
    function linkGoogleAsync(session:SessionPtr, accessToken:String):Promise<Unit>;
    function linkGameCenterAsync(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String):Promise<Unit>;
    function linkAppleAsync(session:SessionPtr, token:String):Promise<Unit>;
    function linkSteamAsync(session:SessionPtr, token:String):Promise<Unit>;
    function linkCustomAsync(session:SessionPtr, id:String):Promise<Unit>;
    function unlinkFacebookAsync(session:SessionPtr, accessToken:String):Promise<Unit>;
    function unlinkEmailAsync(session:SessionPtr, email:String, password:String):Promise<Unit>;
    function unlinkDeviceAsync(session:SessionPtr, id:String):Promise<Unit>;
    function unlinkGoogleAsync(session:SessionPtr, accessToken:String):Promise<Unit>;
    function unlinkGameCenterAsync(session:SessionPtr, playerId:String, bundleId:String, timestampSeconds:NTimestamp, salt:String, signature:String, publicKeyUrl:String):Promise<Unit>;
    function unlinkAppleAsync(session:SessionPtr, token:String):Promise<Unit>;
    function unlinkSteamAsync(session:SessionPtr, token:String):Promise<Unit>;
    function unlinkCustomAsync(session:SessionPtr, id:String):Promise<Unit>;
    function importFacebookFriendsAsync(session:SessionPtr, token:String, ?reset:Bool):Promise<Unit>;

    // ===== Account / 账号 =====

    /** Get the current user's account details. / 获取当前用户的账号详情。 */
    function getAccount(session:SessionPtr, ?successCallback:NAccount->Void, ?errorCallback:ErrorCallback):Void;
    /** Permanently delete the current user's account. / 永久删除当前用户的账号。 */
    function deleteAccount(session:SessionPtr, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Update the current user's profile fields. / 更新当前用户的个人资料字段。 */
    function updateAccount(session:SessionPtr, ?username:String, ?displayName:String, ?avatarUrl:String, ?langTag:String, ?location:String, ?timezone:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    function getAccountAsync(session:SessionPtr):Promise<NAccount>;
    function deleteAccountAsync(session:SessionPtr):Promise<Unit>;
    function updateAccountAsync(session:SessionPtr, ?username:String, ?displayName:String, ?avatarUrl:String, ?langTag:String, ?location:String, ?timezone:String):Promise<Unit>;

    // ===== Users / 用户 =====

    /** Fetch user profiles by ID, username, or Facebook ID. / 通过 ID、用户名或 Facebook ID 获取用户资料。 */
    function getUsers(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?facebookIds:Array<String>, ?successCallback:NUsers->Void, ?errorCallback:ErrorCallback):Void;
    function getUsersAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?facebookIds:Array<String>):Promise<NUsers>;

    // ===== Friends / 好友 =====

    /** Add friends by ID or username. / 通过 ID 或用户名添加好友。 */
    function addFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Remove friends by ID or username. / 通过 ID 或用户名删除好友。 */
    function deleteFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Block users by ID or username. / 通过 ID 或用户名屏蔽用户。 */
    function blockFriends(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** List friends with optional state filter and pagination. / 列出好友（支持状态过滤和分页）。 */
    function listFriends(session:SessionPtr, ?limit:Int, ?state:NFriendState, ?cursor:String, ?successCallback:NFriendList->Void, ?errorCallback:ErrorCallback):Void;
    function addFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit>;
    function deleteFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit>;
    function blockFriendsAsync(session:SessionPtr, ids:Array<String>, ?usernames:Array<String>):Promise<Unit>;
    function listFriendsAsync(session:SessionPtr, ?limit:Int, ?state:NFriendState, ?cursor:String):Promise<NFriendList>;

    // ===== Groups / 群组 =====

    /** Create a new group. / 创建一个新群组。 */
    function createGroup(session:SessionPtr, name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?maxCount:Int, ?successCallback:NGroup->Void, ?errorCallback:ErrorCallback):Void;
    /** Delete a group by ID. / 通过 ID 删除群组。 */
    function deleteGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Add users to a group. / 将用户添加到群组。 */
    function addGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** List users in a group. / 列出群组中的用户。 */
    function listGroupUsers(session:SessionPtr, groupId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NGroupUserList->Void, ?errorCallback:ErrorCallback):Void;
    /** Kick users from a group. / 将用户踢出群组。 */
    function kickGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Join a group. / 加入群组。 */
    function joinGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Leave a group. / 离开群组。 */
    function leaveGroup(session:SessionPtr, groupId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** List groups by name search. / 按名称搜索列出群组。 */
    function listGroups(session:SessionPtr, name:String, ?limit:Int, ?cursor:String, ?successCallback:NGroupList->Void, ?errorCallback:ErrorCallback):Void;
    /** List groups the current user belongs to. / 列出当前用户所属的群组。 */
    function listUserGroups(session:SessionPtr, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NUserGroupList->Void, ?errorCallback:ErrorCallback):Void;
    /** List groups a specific user belongs to. / 列出指定用户所属的群组。 */
    function listUserGroupsForUser(session:SessionPtr, userId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String, ?successCallback:NUserGroupList->Void, ?errorCallback:ErrorCallback):Void;
    /** Promote users in a group (elevate role). / 提升群组中用户的角色。 */
    function promoteGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Demote users in a group (lower role). / 降低群组中用户的角色。 */
    function demoteGroupUsers(session:SessionPtr, groupId:String, ids:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    /** Update a group's properties. / 更新群组属性。 */
    function updateGroup(session:SessionPtr, groupId:String, ?name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    // Async group variants / 异步群组方法
    function createGroupAsync(session:SessionPtr, name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool, ?maxCount:Int):Promise<NGroup>;
    function deleteGroupAsync(session:SessionPtr, groupId:String):Promise<Unit>;
    function addGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit>;
    function listGroupUsersAsync(session:SessionPtr, groupId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NGroupUserList>;
    function kickGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit>;
    function joinGroupAsync(session:SessionPtr, groupId:String):Promise<Unit>;
    function leaveGroupAsync(session:SessionPtr, groupId:String):Promise<Unit>;
    function listGroupsAsync(session:SessionPtr, name:String, ?limit:Int, ?cursor:String):Promise<NGroupList>;
    function listUserGroupsAsync(session:SessionPtr, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NUserGroupList>;
    function listUserGroupsForUserAsync(session:SessionPtr, userId:String, ?limit:Int, ?state:NUserGroupState, ?cursor:String):Promise<NUserGroupList>;
    function promoteGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit>;
    function demoteGroupUsersAsync(session:SessionPtr, groupId:String, ids:Array<String>):Promise<Unit>;
    function updateGroupAsync(session:SessionPtr, groupId:String, ?name:String, ?description:String, ?avatarUrl:String, ?langTag:String, ?open:Bool):Promise<Unit>;

    // ===== Leaderboards / 排行榜 =====

    /** List leaderboard records. / 列出排行榜记录。 */
    function listLeaderboardRecords(session:SessionPtr, leaderboardId:String, ?ownerIds:Array<String>, ?limit:Int, ?cursor:String, ?successCallback:NLeaderboardRecordList->Void, ?errorCallback:ErrorCallback):Void;
    /** List leaderboard records around a specific owner. / 列出指定用户周围的排行榜记录。 */
    function listLeaderboardRecordsAroundOwner(session:SessionPtr, leaderboardId:String, ownerId:String, ?limit:Int, ?successCallback:NLeaderboardRecordList->Void, ?errorCallback:ErrorCallback):Void;
    /** Write a record to a leaderboard. / 向排行榜写入一条记录。 */
    function writeLeaderboardRecord(session:SessionPtr, leaderboardId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String, ?successCallback:NLeaderboardRecord->Void, ?errorCallback:ErrorCallback):Void;
    /** Delete a leaderboard record. / 删除排行榜记录。 */
    function deleteLeaderboardRecord(session:SessionPtr, leaderboardId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    function listLeaderboardRecordsAsync(session:SessionPtr, leaderboardId:String, ?ownerIds:Array<String>, ?limit:Int, ?cursor:String):Promise<NLeaderboardRecordList>;
    function listLeaderboardRecordsAroundOwnerAsync(session:SessionPtr, leaderboardId:String, ownerId:String, ?limit:Int):Promise<NLeaderboardRecordList>;
    function writeLeaderboardRecordAsync(session:SessionPtr, leaderboardId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String):Promise<NLeaderboardRecord>;
    function deleteLeaderboardRecordAsync(session:SessionPtr, leaderboardId:String):Promise<Unit>;

    // ===== Tournaments / 锦标赛 =====

    /** List tournaments with optional category/time filters. / 列出锦标赛（支持分类/时间过滤）。 */
    function listTournaments(session:SessionPtr, ?categoryStart:Int, ?categoryEnd:Int, ?startTime:Int, ?endTime:Int, ?limit:Int, ?cursor:String, ?successCallback:NTournamentList->Void, ?errorCallback:ErrorCallback):Void;
    /** List tournament records. / 列出锦标赛记录。 */
    function listTournamentRecords(session:SessionPtr, tournamentId:String, ?limit:Int, ?cursor:String, ?ownerIds:Array<String>, ?successCallback:NTournamentRecordList->Void, ?errorCallback:ErrorCallback):Void;
    /** List tournament records around a specific owner. / 列出指定用户周围的锦标赛记录。 */
    function listTournamentRecordsAroundOwner(session:SessionPtr, tournamentId:String, ownerId:String, ?limit:Int, ?successCallback:NTournamentRecordList->Void, ?errorCallback:ErrorCallback):Void;
    /** Write a record to a tournament. / 向锦标赛写入一条记录。 */
    function writeTournamentRecord(session:SessionPtr, tournamentId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String, ?successCallback:NLeaderboardRecord->Void, ?errorCallback:ErrorCallback):Void;
    /** Join a tournament. / 加入锦标赛。 */
    function joinTournament(session:SessionPtr, tournamentId:String, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    function listTournamentsAsync(session:SessionPtr, ?categoryStart:Int, ?categoryEnd:Int, ?startTime:Int, ?endTime:Int, ?limit:Int, ?cursor:String):Promise<NTournamentList>;
    function listTournamentRecordsAsync(session:SessionPtr, tournamentId:String, ?limit:Int, ?cursor:String, ?ownerIds:Array<String>):Promise<NTournamentRecordList>;
    function listTournamentRecordsAroundOwnerAsync(session:SessionPtr, tournamentId:String, ownerId:String, ?limit:Int):Promise<NTournamentRecordList>;
    function writeTournamentRecordAsync(session:SessionPtr, tournamentId:String, score:haxe.Int64, ?subscore:haxe.Int64, ?metadata:String):Promise<NLeaderboardRecord>;
    function joinTournamentAsync(session:SessionPtr, tournamentId:String):Promise<Unit>;

    // ===== Matches / 比赛 =====

    /** List running matches with optional filters. / 列出正在进行的比赛（支持过滤）。 */
    function listMatches(session:SessionPtr, ?minSize:Int, ?maxSize:Int, ?limit:Int, ?label:String, ?query:String, ?authoritative:Bool, ?successCallback:NMatchList->Void, ?errorCallback:ErrorCallback):Void;
    function listMatchesAsync(session:SessionPtr, ?minSize:Int, ?maxSize:Int, ?limit:Int, ?label:String, ?query:String, ?authoritative:Bool):Promise<NMatchList>;

    // ===== Notifications / 通知 =====

    /** List notifications for the current user. / 列出当前用户的通知。 */
    function listNotifications(session:SessionPtr, ?limit:Int, ?cacheableCursor:String, ?successCallback:NNotificationList->Void, ?errorCallback:ErrorCallback):Void;
    /** Delete one or more notifications by ID. / 按 ID 删除一条或多条通知。 */
    function deleteNotifications(session:SessionPtr, notificationIds:Array<String>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    function listNotificationsAsync(session:SessionPtr, ?limit:Int, ?cacheableCursor:String):Promise<NNotificationList>;
    function deleteNotificationsAsync(session:SessionPtr, notificationIds:Array<String>):Promise<Unit>;

    // ===== Channel Messages / 频道消息 =====

    /** List messages from a chat channel (REST API). / 列出聊天频道的消息（REST API）。 */
    function listChannelMessages(session:SessionPtr, channelId:String, ?limit:Int, ?cursor:String, ?forward:Bool, ?successCallback:NChannelMessageList->Void, ?errorCallback:ErrorCallback):Void;
    function listChannelMessagesAsync(session:SessionPtr, channelId:String, ?limit:Int, ?cursor:String, ?forward:Bool):Promise<NChannelMessageList>;

    // ===== Storage / 存储 =====

    /** List storage objects in a collection. / 列出存储集合中的对象。 */
    function listStorageObjects(session:SessionPtr, collection:String, ?limit:Int, ?cursor:String, ?successCallback:NStorageObjectList->Void, ?errorCallback:ErrorCallback):Void;
    /** List storage objects for a specific user. / 列出指定用户的存储对象。 */
    function listUsersStorageObjects(session:SessionPtr, collection:String, userId:String, ?limit:Int, ?cursor:String, ?successCallback:NStorageObjectList->Void, ?errorCallback:ErrorCallback):Void;
    /** Write one or more storage objects. / 写入一个或多个存储对象。 */
    function writeStorageObjects(session:SessionPtr, objects:Array<NStorageObjectWrite>, ?successCallback:NStorageObjectAcks->Void, ?errorCallback:ErrorCallback):Void;
    /** Read one or more storage objects by ID. / 按 ID 读取一个或多个存储对象。 */
    function readStorageObjects(session:SessionPtr, objectIds:Array<NReadStorageObjectId>, ?successCallback:NStorageObjects->Void, ?errorCallback:ErrorCallback):Void;
    /** Delete one or more storage objects by ID. / 按 ID 删除一个或多个存储对象。 */
    function deleteStorageObjects(session:SessionPtr, objectIds:Array<NDeleteStorageObjectId>, ?successCallback:Void->Void, ?errorCallback:ErrorCallback):Void;
    function listStorageObjectsAsync(session:SessionPtr, collection:String, ?limit:Int, ?cursor:String):Promise<NStorageObjectList>;
    function listUsersStorageObjectsAsync(session:SessionPtr, collection:String, userId:String, ?limit:Int, ?cursor:String):Promise<NStorageObjectList>;
    function writeStorageObjectsAsync(session:SessionPtr, objects:Array<NStorageObjectWrite>):Promise<NStorageObjectAcks>;
    function readStorageObjectsAsync(session:SessionPtr, objectIds:Array<NReadStorageObjectId>):Promise<NStorageObjects>;
    function deleteStorageObjectsAsync(session:SessionPtr, objectIds:Array<NDeleteStorageObjectId>):Promise<Unit>;

    // ===== RPC / 远程过程调用 =====

    /** Call a server-side RPC function with session authentication. / 使用会话认证调用服务端 RPC 函数。 */
    function rpc(session:SessionPtr, id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:ErrorCallback):Void;
    /** Call a server-side RPC function with an HTTP key. / 使用 HTTP key 调用服务端 RPC 函数。 */
    function rpcWithHttpKey(httpKey:String, id:String, ?payload:String, ?successCallback:NRpc->Void, ?errorCallback:ErrorCallback):Void;
    function rpcAsync(session:SessionPtr, id:String, ?payload:String):Promise<NRpc>;
    function rpcWithHttpKeyAsync(httpKey:String, id:String, ?payload:String):Promise<NRpc>;
}

typedef ClientPtr = ClientInterface;
