package nakama.transport;

import haxe.Http;
import haxe.io.BytesOutput;

/**
 * Default HTTP transport implementation using haxe.Http.
 * This provides a cross-platform HTTP client that works on all Haxe targets.
 * Requests are queued and processed synchronously in the tick() method.
 *
 * 默认的 HTTP 传输实现，基于 haxe.Http。
 * 提供可在所有 Haxe 目标平台上运行的跨平台 HTTP 客户端。
 * 请求排队后在 tick() 方法中同步处理。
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
     * Requests are dequeued and executed synchronously one by one.
     *
     * 处理待处理请求队列。
     * 请求按顺序出队并同步执行。
     */
    public function tick():Void {
        // Process any pending requests.
        // In haxe.Http, requests are processed synchronously when send() is called,
        // but we process the queue here for compatibility with the tick-based model.
        // haxe.Http 中请求在调用 send() 时同步处理，
        // 但这里通过队列模型保持与 tick 机制的兼容性。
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

    /**
     * Build the URL, create the haxe.Http object, send the request, and invoke the callback.
     * 构建 URL、创建 haxe.Http 对象、发送请求并调用回调。
     */
    function executeRequest(req:NHttpRequest, callback:NHttpResponseCallback):Void {
        var url = buildUrl(req.path, req.queryArgs);
        var http = new Http(url);

        #if (sys || hxnodejs)
        http.cnxTimeout = timeout / 1000;
        #end

        // Set headers / 设置请求头
        for (key in req.headers.keys()) {
            http.setHeader(key, req.headers[key]);
        }

        // Set the request body / 设置请求体
        if (req.body != null && req.body.length > 0) {
            http.setPostData(req.body);
        }

        var lastStatus:Int = 200;
        var finished:Bool = false;

        http.onData = function(data:String) {
            if (finished) return;
            finished = true;
            callback({
                statusCode: lastStatus,
                body: data,
                errorMessage: ""
            });
        };

        http.onError = function(error:String) {
            if (finished) return;
            finished = true;
            callback({
                statusCode: lastStatus,
                body: "",
                errorMessage: error
            });
        };

        http.onStatus = function(status:Int) {
            lastStatus = status;
        };

        switch (req.method) {
            case GET:
                http.request(false);
            case POST:
                http.request(true);
            case PUT, DEL:
                var methodStr:String = req.method == PUT ? "PUT" : "DELETE";
                var responseBytes = new BytesOutput();
                http.customRequest(true, responseBytes, methodStr);
                if (!finished) {
                    finished = true;
                    var data = responseBytes.getBytes().toString();
                    callback({
                        statusCode: lastStatus,
                        body: data,
                        errorMessage: ""
                    });
                }
        }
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

        var first = true;
        for (key in queryArgs.keys()) {
            if (first) {
                url += "?";
                first = false;
            } else {
                url += "&";
            }
            url += StringTools.urlEncode(key) + "=" + StringTools.urlEncode(queryArgs[key]);
        }

        return url;
    }
}
