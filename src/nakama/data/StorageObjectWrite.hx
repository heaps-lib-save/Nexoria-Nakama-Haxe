package nakama.data;

import nakama.Types.NStoragePermissionRead;
import nakama.Types.NStoragePermissionWrite;

/**
 * A storage object to write to the server.
 * 要写入服务器的存储对象。
 */
typedef NStorageObjectWrite = {
    /** The collection (bucket) to write to. / 要写入的集合（存储桶）。 */
    var collection:String;
    /** The key uniquely identifying the object. / 唯一标识此对象的键。 */
    var key:String;
    /** The value content to store (JSON-encoded). / 要存储的值内容（JSON 编码）。 */
    var value:String;
    /** The expected version hash for optimistic concurrency (empty for new objects). / 乐观并发的预期版本哈希（新对象为空）。 */
    var version:String;
    /** The read permission setting for this object. / 此对象的读取权限设置。 */
    var permissionRead:NStoragePermissionRead;
    /** The write permission setting for this object. / 此对象的写入权限设置。 */
    var permissionWrite:NStoragePermissionWrite;
}
