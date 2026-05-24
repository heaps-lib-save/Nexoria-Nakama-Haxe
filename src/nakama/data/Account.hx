package nakama.data;

import nakama.data.AccountDevice.NAccountDevice;

/**
 * A user account in the Nakama server.
 * Nakama 服务器中的用户帐号。
 */
typedef NAccount = {
    /** The user profile. / 用户个人资料。 */
    var user:NUser;
    /** The wallet balance (virtual currency). / 钱包余额（虚拟货币）。 */
    var wallet:String;
    /** The email address associated with the account. / 与帐号关联的电子邮件地址。 */
    var email:String;
    /** The devices associated with the account. / 与帐号关联的设备列表。 */
    var devices:Array<NAccountDevice>;
    /** A custom identifier for the account. / 帐号的自定义标识符。 */
    var customId:String;
    /** The UNIX time at which the account was verified. / 帐号通过验证的 UNIX 时间戳。 */
    var verifyTime:Int;
    /** The UNIX time at which the account was disabled. / 帐号被禁用的 UNIX 时间戳。 */
    var disableTime:Int;
}
