package nakama;

/**
 * Nakama Haxe Client SDK — main entry point and version info.
 * Nakama Haxe 客户端 SDK — 入口模块和版本信息。
 *
 * Usage / 用法:
 * ```
 * var params:ClientParameters = {
 *     serverKey: "defaultkey",
 *     host: "127.0.0.1",
 *     port: 7350,
 *     ssl: false,
 *     timeoutMs: 5000
 * };
 * var client = ClientFactory.createDefaultClient(params);
 * ```
 *
 * @see https://heroiclabs.com/docs
 */
class Nakama {
    static var SDK_VERSION:String = "2.9.0";

    /** Returns the SDK version string. / 返回 SDK 版本号字符串。 */
    public static function getSdkVersion():String {
        return SDK_VERSION;
    }

    #if (hl || cpp || neko || eval || sys)
    /**
     * Main entry point for testing. Not used in library mode.
     * 测试用主入口，库模式下不使用。
     */
    static function main():Void {
        #if LOGS_ENABLED
        Logger.initWithConsoleSink(Debug);
        Logger.info('Nakama Haxe SDK v$SDK_VERSION');
        #end
    }
    #end
}
