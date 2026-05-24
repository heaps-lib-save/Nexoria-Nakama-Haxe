package;

import nakama.data.User.NUser;
import nakama.data.Account.NAccount;

import nakama.data.Group.NGroup;
import nakama.data.LeaderboardRecordList.NLeaderboardRecordList;
import nakama.data.LeaderboardRecord.NLeaderboardRecord;
import nakama.data.Match.NMatch;
import nakama.data.StorageObject.NStorageObject;
import nakama.data.Tournament.NTournament;
import nakama.data.Notification.NNotification;
import nakama.data.Rpc.NRpc;
import nakama.data.Users.NUsers;
import nakama.data.UserGroup.NUserGroup;
import nakama.data.FriendList.NFriendList;
import nakama.data.GroupList.NGroupList;
import nakama.data.UserGroupList.NUserGroupList;
import nakama.data.GroupUserList.NGroupUserList;
import nakama.data.GroupUser.NGroupUser;
import nakama.data.TournamentList.NTournamentList;
import nakama.data.TournamentRecordList.NTournamentRecordList;

import nakama.data.MatchList.NMatchList;
import nakama.data.NotificationList.NNotificationList;
import nakama.data.ChannelMessageList.NChannelMessageList;
import nakama.data.StorageObjectList.NStorageObjectList;
import nakama.data.StorageObjectList.NStorageObjects;
import nakama.data.StorageObjectWrite.NStorageObjectWrite;
import nakama.data.StorageObjectAck.NStorageObjectAcks;
import nakama.data.StorageObjectId.NReadStorageObjectId;
import nakama.data.StorageObjectId.NDeleteStorageObjectId;
import nakama.data.ChannelMessage.NChannelMessage;

import nakama.ClientInterface.ErrorCallback;

import nakama.Types.NFriendState;
import nakama.Types.NTimestamp;
import nakama.Types.NStringMap;
import nakama.Types.NUserGroupState;
import nakama.Types.NChannelType;
import nakama.Types.NBytes;
import nakama.Types.NStringDoubleMap;
import nakama.Types.NHttpReqMethod;
import nakama.Types.DEFAULT_PORT;

import nakama.SessionInterface.SessionPtr;
import nakama.ClientInterface.ClientPtr;
import nakama.Error.NError;

import nakama.realtime.rtData.Channel.NChannel;
import nakama.realtime.rtData.MatchmakerMatched.NMatchmakerMatched;
import nakama.realtime.rtData.Party.NParty;
import nakama.realtime.rtData.RtError.NRtError;
import nakama.realtime.rtData.ChannelMessageAck.NChannelMessageAck;
import nakama.realtime.rtData.MatchmakerTicket.NMatchmakerTicket;
import nakama.realtime.rtData.Status.NStatus;
import nakama.realtime.rtData.PartyMatchmakerTicket.NPartyMatchmakerTicket;
import nakama.realtime.rtData.PartyJoinRequest.NPartyJoinRequest;
import nakama.realtime.rtData.ChannelPresenceEvent.NChannelPresenceEvent;
import nakama.realtime.rtData.MatchData.NMatchData;
import nakama.realtime.rtData.MatchPresenceEvent.NMatchPresenceEvent;
import nakama.realtime.rtData.PartyClose.NPartyClose;
import nakama.realtime.rtData.PartyData.NPartyData;
import nakama.realtime.rtData.PartyLeader.NPartyLeader;
import nakama.realtime.rtData.PartyPresenceEvent.NPartyPresenceEvent;
import nakama.realtime.rtData.StatusPresenceEvent.NStatusPresenceEvent;
import nakama.realtime.rtData.StreamPresenceEvent.NStreamPresenceEvent;
import nakama.realtime.rtData.Stream.NStream;
import nakama.realtime.rtData.StreamData.NStreamData;

import nakama.realtime.RtClientInterface.RtErrorCallback;
import nakama.realtime.RtClientInterface.RtClientPtr;
import nakama.Types.NRtTransportType;

import nakama.transport.RtTransportInterface.RtTransportPtr;
import nakama.transport.RtTransportInterface.RtConnectCallback;
import nakama.transport.RtTransportInterface.RtDisconnectCallback;
import nakama.transport.RtTransportInterface.RtTransportErrorCallback;
import nakama.transport.RtTransportInterface.RtMessageCallback;

import nakama.transport.HttpTransportInterface.NHttpRequest;
import nakama.transport.HttpTransportInterface.NHttpResponseCallback;
import nakama.transport.HttpTransportInterface.NHttpResponse;