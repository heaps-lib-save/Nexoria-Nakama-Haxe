package nakama.data;

/**
 * An identifier used to read a storage object.
 * 用于读取存储对象的标识符。
 */
typedef NReadStorageObjectId = {
    /** The collection the object belongs to. / 对象所属的集合。 */
    var collection:String;
    /** The key of the object. / 对象的键。 */
    var key:String;
    /** The ID of the user who owns the object. / 拥有对象的用户 ID。 */
    var userId:String;
}

/**
 * An identifier used to delete a storage object.
 * 用于删除存储对象的标识符。
 */
typedef NDeleteStorageObjectId = {
    /** The collection the object belongs to. / 对象所属的集合。 */
    var collection:String;
    /** The key of the object. / 对象的键。 */
    var key:String;
    /** The version hash for optimistic concurrency control. / 用于乐观并发控制的版本哈希。 */
    var version:String;
}
