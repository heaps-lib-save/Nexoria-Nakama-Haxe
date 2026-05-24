package nakama.realtime;

import nakama.realtime.rtData.*;
import nakama.data.*;

/**
 * Listener interface for receiving real-time socket events from Nakama server.
 * 用于接收 Nakama 服务端实时 Socket 事件的监听器接口。
 */
interface RtClientListenerInterface {
    /** Socket connected successfully. / Socket 连接成功。 */
    function onConnect():Void;

    /** Socket disconnected. / Socket 断开连接。 */
    function onDisconnect(info:RtClientDisconnectInfo):Void;

    /** An error occurred on the socket. / Socket 发生错误。 */
    function onError(error:NRtError):Void;

    /** A chat message was received in a joined channel. / 在已加入的频道中收到聊天消息。 */
    function onChannelMessage(message:NChannelMessage):Void;

    /** A user joined or left a channel. / 有用户加入或离开频道。 */
    function onChannelPresence(presence:NChannelPresenceEvent):Void;

    /** Matchmaker found a match for the user. / 匹配器为用户找到了匹配。 */
    function onMatchmakerMatched(matched:NMatchmakerMatched):Void;

    /** Match data was received from another player. / 收到其他玩家的比赛数据。 */
    function onMatchData(matchData:NMatchData):Void;

    /** A player joined or left a match. / 有玩家加入或离开比赛。 */
    function onMatchPresence(matchPresence:NMatchPresenceEvent):Void;

    /** New notifications were received. / 收到新通知。 */
    function onNotifications(notifications:NNotificationList):Void;

    /** The user joined a party. / 用户加入了一个组队。 */
    function onParty(party:NParty):Void;

    /** The party was closed or the user was removed. / 组队关闭或用户被移除。 */
    function onPartyClosed(partyClose:NPartyClose):Void;

    /** Custom party data was received. / 收到自定义组队数据。 */
    function onPartyData(partyData:NPartyData):Void;

    /** A join request was received for the party. / 收到加入组队的请求。 */
    function onPartyJoinRequest(joinRequest:NPartyJoinRequest):Void;

    /** The party leader changed. / 组队队长变更。 */
    function onPartyLeader(partyLeader:NPartyLeader):Void;

    /** A party matchmaker ticket was received. / 收到组队匹配器票据。 */
    function onPartyMatchmakerTicket(ticket:NPartyMatchmakerTicket):Void;

    /** A presence event occurred within the party. / 组队内发生存在状态事件。 */
    function onPartyPresence(presenceEvent:NPartyPresenceEvent):Void;

    /** Status presence updates received from followed users. / 收到关注用户的状态更新。 */
    function onStatusPresence(presence:NStatusPresenceEvent):Void;

    /** Stream presence updates received. / 收到流存在状态更新。 */
    function onStreamPresence(presence:NStreamPresenceEvent):Void;

    /** Stream data was received. / 收到流数据。 */
    function onStreamData(data:NStreamData):Void;
}

typedef RtClientListenerPtr = RtClientListenerInterface;
