package nakama;

/**
 * Logger for the Nakama SDK. Supports custom sinks and configurable log levels.
 * Nakama SDK 日志记录器。支持自定义 sink 和可配置日志级别。
 */
class Logger {
    static var sink:LogSinkPtr;
    static var level:NLogLevel = Info;

    /**
     * Initialize logger with a console log sink.
     * @param level logging boundary
     */
    public static function initWithConsoleSink(?level:NLogLevel):Void {
        if (level != null) Logger.level = level;
        sink = new ConsoleLogSink();
    }

    /**
     * Initialize logger with custom log sink.
     * @param customSink custom log sink
     * @param level logging boundary
     */
    public static function init(customSink:LogSinkPtr, ?level:NLogLevel):Void {
        sink = customSink;
        if (level != null) Logger.level = level;
    }

    public static function getSink():LogSinkPtr return sink;
    public static function setSink(s:LogSinkPtr):Void { sink = s; }
    public static function setLevel(l:NLogLevel):Void { level = l; }
    public static function getLevel():NLogLevel return level;

    static function shouldLog(msgLevel:NLogLevel):Bool {
        return msgLevel.getIndex() >= level.getIndex();
    }

    public static function debug(message:String, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Debug)) log(Debug, message, moduleName, func);
    }

    public static function info(message:String, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Info)) log(Info, message, moduleName, func);
    }

    public static function warn(message:String, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Warn)) log(Warn, message, moduleName, func);
    }

    public static function error(message:String, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Error)) log(Error, message, moduleName, func);
    }

    public static function fatal(message:String, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Fatal)) log(Fatal, message, moduleName, func);
    }

    static function log(msgLevel:NLogLevel, message:String, ?moduleName:String, ?func:String):Void {
        if (sink == null) return;
        var formatted = message;
        if (moduleName != null && moduleName.length > 0) {
            formatted = '[$moduleName] $formatted';
        }
        sink.log(msgLevel, formatted, func);
    }

    public static function format(msgLevel:NLogLevel, moduleName:String, funcName:String, formatStr:String, args:Array<Dynamic>):Void {
        if (!shouldLog(msgLevel)) return;
        var message = formatStr;
        for (i in 0...args.length) {
            message = StringTools.replace(message, "%s", Std.string(args[i]));
            message = StringTools.replace(message, "%d", Std.string(args[i]));
            message = StringTools.replace(message, "%f", Std.string(args[i]));
        }
        log(msgLevel, message, moduleName, funcName);
    }

    public static function errorFromNError(nError:NError, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Error)) {
            log(Error, nError.message, moduleName, func);
        }
    }

    public static function errorFromNRtError(rtError:nakama.realtime.rtData.RtError.NRtError, ?moduleName:String, ?func:String):Void {
        if (shouldLog(Error)) {
            log(Error, rtError.message, moduleName, func);
        }
    }

    public static function flush():Void {
        if (sink != null) sink.flush();
    }
}

/** Logging convenience functions - only active when LOGS_ENABLED is set */
#if LOGS_ENABLED
class LogMacros {
    public static function nlogDebug(message:String):Void {
        nakama.Logger.debug(message);
    }
    public static function nlogInfo(message:String):Void {
        nakama.Logger.info(message);
    }
    public static function nlogWarn(message:String):Void {
        nakama.Logger.warn(message);
    }
    public static function nlogError(message:String):Void {
        nakama.Logger.error(message);
    }
    public static function nlogFatal(message:String):Void {
        nakama.Logger.fatal(message);
    }
}
#end
