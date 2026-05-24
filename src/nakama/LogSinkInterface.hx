package nakama;

/**
 * Log levels for the Nakama SDK.
 */
enum NLogLevel {
    Debug;  // 1 - Debug information
    Info;   // 2 - General information
    Warn;   // 3 - Warnings
    Error;  // 4 - Errors
    Fatal;  // 5 - Fatal errors
}

/**
 * Interface for custom log sinks.
 */
interface LogSinkInterface {
    function log(level:NLogLevel, message:String, ?func:String):Void;
    function flush():Void;
}

typedef LogSinkPtr = LogSinkInterface;
