package nakama;

/**
 * Default console log sink that writes log messages to the standard output.
 */
class ConsoleLogSink implements LogSinkInterface {
    public function new() {}

    public function log(level:NLogLevel, message:String, ?func:String):Void {
        var prefix = switch (level) {
            case Debug: "[DEBUG]";
            case Info:  "[INFO]";
            case Warn:  "[WARN]";
            case Error: "[ERROR]";
            case Fatal: "[FATAL]";
        }

        var funcPart = func != null ? ' $func:' : "";
        #if sys
        Sys.println('$prefix$funcPart $message');
        #elseif js
        js.Browser.console.log('$prefix$funcPart $message');
        #end
    }

    public function flush():Void {
        // No-op for console sink
    }
}
