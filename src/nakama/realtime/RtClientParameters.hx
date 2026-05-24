package nakama.realtime;

import nakama.realtime.rtData.*;
import nakama.data.*;
import nakama.transport.*;

/**
 * Parameters for creating a real-time client.
 */
typedef RtClientParameters = {
    /** The host address of the server. Defaults to "127.0.0.1". */
    var host:String;
    /** The port number of the server. Default is 7350 for non-SSL, 443 for SSL. */
    var port:Int;
    /** Set to true for SSL connections. Defaults to false. */
    var ssl:Bool;
}
