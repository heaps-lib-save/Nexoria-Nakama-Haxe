package nakama.realtime;

import nakama.realtime.rtData.*;
import nakama.data.*;

/**
 * A default listener implementation that allows setting callbacks for specific events
 * without creating a full custom class.
 */
class RtDefaultClientListener implements RtClientListenerInterface {
    public var connectCallback:Void->Void;
    public var disconnectCallback:RtClientDisconnectInfo->Void;
    public var errorCallback:NRtError->Void;
    public var channelMessageCallback:NChannelMessage->Void;
    public var channelPresenceCallback:NChannelPresenceEvent->Void;
    public var matchmakerMatchedCallback:NMatchmakerMatched->Void;
    public var matchDataCallback:NMatchData->Void;
    public var matchPresenceCallback:NMatchPresenceEvent->Void;
    public var notificationsCallback:NNotificationList->Void;
    public var partyCallback:NParty->Void;
    public var partyClosedCallback:NPartyClose->Void;
    public var partyDataCallback:NPartyData->Void;
    public var partyJoinRequestCallback:NPartyJoinRequest->Void;
    public var partyLeaderCallback:NPartyLeader->Void;
    public var partyMatchmakerTicketCallback:NPartyMatchmakerTicket->Void;
    public var partyPresenceCallback:NPartyPresenceEvent->Void;
    public var statusPresenceCallback:NStatusPresenceEvent->Void;
    public var streamPresenceCallback:NStreamPresenceEvent->Void;
    public var streamDataCallback:NStreamData->Void;

    public function new() {}

    public function onConnect():Void { if (connectCallback != null) connectCallback(); }
    public function onDisconnect(info:RtClientDisconnectInfo):Void { if (disconnectCallback != null) disconnectCallback(info); }
    public function onError(error:NRtError):Void { if (errorCallback != null) errorCallback(error); }
    public function onChannelMessage(message:NChannelMessage):Void { if (channelMessageCallback != null) channelMessageCallback(message); }
    public function onChannelPresence(presence:NChannelPresenceEvent):Void { if (channelPresenceCallback != null) channelPresenceCallback(presence); }
    public function onMatchmakerMatched(matched:NMatchmakerMatched):Void { if (matchmakerMatchedCallback != null) matchmakerMatchedCallback(matched); }
    public function onMatchData(matchData:NMatchData):Void { if (matchDataCallback != null) matchDataCallback(matchData); }
    public function onMatchPresence(matchPresence:NMatchPresenceEvent):Void { if (matchPresenceCallback != null) matchPresenceCallback(matchPresence); }
    public function onNotifications(notifications:NNotificationList):Void { if (notificationsCallback != null) notificationsCallback(notifications); }
    public function onParty(party:NParty):Void { if (partyCallback != null) partyCallback(party); }
    public function onPartyClosed(partyClose:NPartyClose):Void { if (partyClosedCallback != null) partyClosedCallback(partyClose); }
    public function onPartyData(partyData:NPartyData):Void { if (partyDataCallback != null) partyDataCallback(partyData); }
    public function onPartyJoinRequest(joinRequest:NPartyJoinRequest):Void { if (partyJoinRequestCallback != null) partyJoinRequestCallback(joinRequest); }
    public function onPartyLeader(partyLeader:NPartyLeader):Void { if (partyLeaderCallback != null) partyLeaderCallback(partyLeader); }
    public function onPartyMatchmakerTicket(ticket:NPartyMatchmakerTicket):Void { if (partyMatchmakerTicketCallback != null) partyMatchmakerTicketCallback(ticket); }
    public function onPartyPresence(presenceEvent:NPartyPresenceEvent):Void { if (partyPresenceCallback != null) partyPresenceCallback(presenceEvent); }
    public function onStatusPresence(presence:NStatusPresenceEvent):Void { if (statusPresenceCallback != null) statusPresenceCallback(presence); }
    public function onStreamPresence(presence:NStreamPresenceEvent):Void { if (streamPresenceCallback != null) streamPresenceCallback(presence); }
    public function onStreamData(data:NStreamData):Void { if (streamDataCallback != null) streamDataCallback(data); }
}
