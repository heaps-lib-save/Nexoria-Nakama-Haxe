package nakama.transport;

import nakama.transport.HttpTransportInterface.InternalStatusCodes;

#if js
import js.html.XMLHttpRequest;
#elseif sys
import haxe.io.Bytes;
import haxe.io.BytesOutput;
import haxe.io.Eof;
import haxe.io.Input;
import haxe.io.Output;
import sys.net.Socket;
#end

/**
 * Default HTTP transport for browsers and system targets.
 * Each tick starts queued requests. Browser requests complete asynchronously.
 *
 * 浏览器和系统目标的默认 HTTP 传输。
 * tick() 启动排队的请求。浏览器请求异步完成。
 */
class HttpTransport implements HttpTransportInterface {
    /** Base URI for all requests. / 所有请求的基础 URI。 */
    var baseUri:String;
    /** Request timeout in milliseconds. / 请求超时时间（毫秒）。 */
    var timeout:Int;
    /** Queue of pending requests with their callbacks. / 待处理请求及其回调的队列。 */
    var pendingRequests:Array<{req:NHttpRequest, cb:NHttpResponseCallback}>;

    /**
     * Constructor. Initializes base URI to localhost:7350 and timeout to 30 seconds.
     * 构造函数。初始化基础 URI 为 localhost:7350，超时时间为 30 秒。
     */
    public function new() {
        baseUri = "http://127.0.0.1:7350";
        timeout = 30000;
        pendingRequests = [];
    }

    /** @inheritdoc */
    public function setBaseUri(uri:String):Void {
        baseUri = uri;
    }

    /** @inheritdoc */
    public function setTimeout(time:Int):Void {
        timeout = time;
    }

    /**
     * Process the pending request queue.
     * Requests are started in queue order.
     *
     * 处理待处理请求队列。
     * 请求按出队顺序启动。
     */
    public function tick():Void {
        while (pendingRequests.length > 0) {
            var pending = pendingRequests.shift();
            executeRequest(pending.req, pending.cb);
        }
    }

    /**
     * Enqueue a request for later processing.
     * 将请求加入队列等待后续处理。
     */
    public function request(req:NHttpRequest, callback:NHttpResponseCallback):Void {
        pendingRequests.push({req: req, cb: callback});
    }

    /**
     * Discard all pending requests immediately.
     * 立即丢弃所有待处理请求。
     */
    public function cancelAllRequests():Void {
        pendingRequests = [];
    }

    function executeRequest(req:NHttpRequest, callback:NHttpResponseCallback):Void {
        var url = buildUrl(req.path, req.queryArgs);
        var method = switch (req.method) {
            case GET: "GET";
            case POST: "POST";
            case PUT: "PUT";
            case DEL: "DELETE";
        };
        var body = req.method != GET && req.body != "" ? req.body : null;

        #if js
        var connectionError:NHttpResponse = null;
        try {
            var xhr = new XMLHttpRequest();
            xhr.open(method, url, true);
            xhr.timeout = timeout > 0 ? timeout : 0;
            for (key in req.headers.keys()) xhr.setRequestHeader(key, req.headers[key]);
            xhr.onload = _ -> {
                callback(xhr.status > 0
                    ? httpResponse(xhr.status, xhr.responseText)
                    : transportFailure(InternalStatusCodes.CONNECTION_ERROR, "HTTP network failure"));
            };
            xhr.onerror = _ -> callback(transportFailure(InternalStatusCodes.CONNECTION_ERROR, "HTTP network failure"));
            xhr.ontimeout = _ -> callback(transportFailure(InternalStatusCodes.CONNECTION_ERROR, "HTTP request timed out"));
            xhr.onabort = _ -> callback(transportFailure(InternalStatusCodes.CANCELLED_BY_USER, "HTTP request aborted"));
            xhr.send(body);
        } catch (error:haxe.Exception) {
            connectionError = transportFailure(InternalStatusCodes.CONNECTION_ERROR, error.message);
        }
        if (connectionError != null) callback(connectionError);
        #elseif sys
        var http = new NativeHttp(url);
        http.cnxTimeout = timeout / 1000;
        for (key in req.headers.keys()) http.setHeader(key, req.headers[key]);
        if (body != null) http.setPostData(body);

        var status = 0;
        var errorMessage:String = null;
        var bytes = new BytesOutput();
        http.onStatus = value -> status = value;
        http.onError = message -> errorMessage = message;
        try {
            http.customRequest(req.method != GET, bytes, null, method);
        } catch (error:haxe.Exception) {
            errorMessage = error.message;
        }
        // sys.Http reports completed HTTP error responses through onError too.
        if (status == 0 || (errorMessage != null && errorMessage != 'Http Error #$status')) {
            callback(transportFailure(InternalStatusCodes.CONNECTION_ERROR, errorMessage));
        } else {
            callback(httpResponse(status, bytes.getBytes().toString()));
        }
        #else
        callback(transportFailure(InternalStatusCodes.NOT_INITIALIZED_ERROR, "HTTP transport unavailable on this target"));
        #end
    }

    static function httpResponse(status:Int, body:String):NHttpResponse {
        return {
            statusCode: status,
            body: body == null ? "" : body,
            errorMessage: status >= 200 && status < 400 ? "" : 'Http Error #$status'
        };
    }

    static function transportFailure(status:Int, message:String):NHttpResponse {
        return {
            statusCode: status,
            body: "",
            errorMessage: message == null || message == "" ? "HTTP network failure" : message
        };
    }

    /**
     * Build a full URL from the base URI, path, and query arguments.
     * 根据基础 URI、路径和查询参数构建完整 URL。
     */
    function buildUrl(path:String, queryArgs:NStringMap):String {
        var url = baseUri;
        if (!StringTools.startsWith(path, "/")) {
            url += "/";
        }
        url += path;

        var separator = url.indexOf("?") == -1 ? "?" : "&";
        for (key in queryArgs.keys()) {
            url += separator + StringTools.urlEncode(key) + "=" + StringTools.urlEncode(queryArgs[key]);
            separator = "&";
        }

        return url;
    }
}

#if sys
private class NativeHttp extends sys.Http {
    override function readHttpResponse(output:Output, socket:Socket):Void {
        // Haxe 4.3 retries EOF indefinitely while reading response headers.
        var original = socket.input;
        @:privateAccess socket.input = new ResponseInput(socket, this);
        try {
            super.readHttpResponse(output, socket);
        } catch (error:haxe.Exception) {
            @:privateAccess socket.input = original;
            throw error;
        }
        @:privateAccess socket.input = original;
    }
}

private class ResponseInput extends Input {
    final socket:Socket;
    final source:Input;
    final http:sys.Http;

    public function new(socket:Socket, http:sys.Http) {
        this.socket = socket;
        this.source = socket.input;
        this.http = http;
    }

    override public function readBytes(bytes:Bytes, position:Int, length:Int):Int {
        if (length == 0) return 0;
        #if eval
        // Plain eval sockets may raise an interpreter-level timeout from recv.
        // TLS streams can already have decrypted data, so keep their own wait.
        if (http.cnxTimeout > 0 && !StringTools.startsWith(http.url, "https://")
            && Socket.select([socket], [], [], http.cnxTimeout).read.length == 0) {
            throw new haxe.Exception("HTTP request timed out");
        }
        #end
        if (http.responseHeaders != null) return source.readBytes(bytes, position, length);
        try {
            var count = source.readBytes(bytes, position, length);
            if (count > 0) return count;
        } catch (_:Eof) {}
        throw new haxe.Exception("Connection closed before HTTP response headers");
    }
}
#end
