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
    var result:Null<T>;
    var error:NError;

    public function new() {
        resolved = false;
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
        onSuccess = success;
        onError = error;
        if (resolved) {
            if (result != null) {
                if (onSuccess != null) onSuccess(result);
            } else if (error != null) {
                if (onError != null) onError(this.error);
            }
        }
        return this;
    }

    /**
     * Resolve the promise with a value. Pass null for Void-typed promises.
     * 用成功值决议 Promise。Void 类型的 Promise 传 null。
     */
    public function resolve(value:Null<T>):Void {
        result = value;
        resolved = true;
        if (onSuccess != null) onSuccess(value);
    }

    /**
     * Reject the promise with an error.
     * 用错误拒绝 Promise。
     */
    public function reject(err:NError):Void {
        error = err;
        resolved = true;
        if (onError != null) onError(err);
    }
}
