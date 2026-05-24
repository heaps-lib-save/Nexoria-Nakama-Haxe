package nakama.realtime.rtData;

/**
 * A real-time exception wrapping an error.
 * 封装错误的实时异常。
 */
class NRtException {
    /** The underlying real-time error. / 底层的实时错误。 */
    public var error:NRtError;

    /** Constructs an exception from an NRtError. / 用NRtError构造异常。 */
    public function new(error:NRtError) {
        this.error = error;
    }

    /** Returns a human-readable string representation. / 返回人类可读的字符串表示。 */
    public function toString():String {
        return 'NRtException: ${error.message}';
    }
}
