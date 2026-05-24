package nakama.data;

import nakama.Types.NStoragePermissionRead;
import nakama.Types.NStoragePermissionWrite;

/**
 * A storage object stored on the Nakama server.
 * 存储在 Nakama 服务器上的一个存储对象。
 */
typedef NStorageObject = {
    /** The collection (bucket) this object belongs to. / 此对象所属的集合（存储桶）。 */
    var collection:String;
    /** The key uniquely identifying the object within its collection. / 在集合中唯一标识此对象的键。 */
    var key:String;
    /** The ID of the user who owns this object. / 拥有此对象的用户 ID。 */
    var userId:String;
    /** The value content of the object (JSON-encoded). / 对象的值内容（JSON 编码）。 */
    var value:String;
    /** The version hash for optimistic concurrency control. / 用于乐观并发控制的版本哈希。 */
    var version:String;
    /** The read permission setting for this object. / 此对象的读取权限设置。 */
    var permissionRead:NStoragePermissionRead;
    /** The write permission setting for this object. / 此对象的写入权限设置。 */
    var permissionWrite:NStoragePermissionWrite;
    /** The UNIX time when the object was created. / 对象创建时的 UNIX 时间戳。 */
    var createTime:Int;
    /** The UNIX time when the object was last updated. / 对象最后更新时的 UNIX 时间戳。 */
    var updateTime:Int;
}
