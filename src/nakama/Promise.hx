package nakama;

/**
 * Simple promise/future implementation for async operations.
 * Provides a cross-platform alternative to haxe.async.Future.
 *
 * 简单的 Promise/Future 异步实现。跨平台替代 haxe.async.Future。
 */
class Promise<T> {
    var onSuccess:T->Void;
    var onError:ErrorCallback;
    var resolved:Bool;
    var rejected:Bool;
    var result:Null<T>;
    var error:NError;

    public function new() {
        resolved = false;
        rejected = false;
    }

    /**
     * Register callbacks for resolution/rejection.
     * If already resolved, calls the appropriate callback immediately.
     *
     * 注册成功/失败回调。如果已决议则立即调用相应回调。
     *
     * @param success Called on resolution with the value. / 决议成功时调用，传入结果值。
     * @param error Called on rejection with the error. / 被拒绝时调用，传入错误。
     * @return this Promise for chaining. / 返回此 Promise 以支持链式调用。
     */
    public function then(success:T->Void, ?error:ErrorCallback):Promise<T> {
        if (!resolved) {
            onSuccess = success;
            onError = error;
        } else if (rejected) {
            if (error != null) error(this.error);
        } else if (success != null) {
            success(result);
        }
        return this;
    }

    /**
     * Resolve the promise with a value. Pass null for Void-typed promises.
     * 用成功值决议 Promise。Void 类型的 Promise 传 null。
     */
    public function resolve(value:Null<T>):Void {
        if (resolved) return;
        result = value;
        resolved = true;
        var callback = onSuccess;
        clearCallbacks();
        if (callback != null) callback(value);
    }

    /**
     * Reject the promise with an error.
     * 用错误拒绝 Promise。
     */
    public function reject(err:NError):Void {
        if (resolved) return;
        error = err;
        resolved = true;
        rejected = true;
        var callback = onError;
        clearCallbacks();
        if (callback != null) callback(err);
    }

    function clearCallbacks():Void {
        onSuccess = null;
        onError = null;
    }
}
