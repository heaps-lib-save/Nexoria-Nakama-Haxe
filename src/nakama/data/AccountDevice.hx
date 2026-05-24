package nakama.data;

import nakama.Types.NStringMap;

/**
 * An account device that is associated with a user.
 * 与用户关联的帐号设备。
 */
typedef NAccountDevice = {
    /** The unique device identifier. / 设备的唯一标识符。 */
    var id:String;
    /** Extra information about the device (key-value map). / 设备的额外信息（键值映射）。 */
    var vars:NStringMap;
}
