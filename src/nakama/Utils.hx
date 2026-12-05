package nakama;

/**
 * Utility functions for the Nakama SDK.
 * Nakama SDK 工具函数。
 */
class Utils {
    /**
     * Get current UNIX time in milliseconds (since Jan 1, 1970).
     * 获取当前 UNIX 毫秒时间戳（自 1970-01-01 以来）。
     *
     * @return UNIX timestamp in milliseconds. / UNIX 毫秒时间戳。
     */
    public static function getUnixTimestampMs():NTimestamp {
        return haxe.Int64.fromFloat(Date.now().getTime());
    }
}
