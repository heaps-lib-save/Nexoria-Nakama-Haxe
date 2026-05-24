package nakama.data;

/**
 * Acknowledgement of a storage object write, returned after a successful write.
 * 存储对象写入的确认信息，在成功写入后返回。
 */
typedef NStorageObjectAck = {
    /** The collection the object belongs to. / 对象所属的集合。 */
    var collection:String;
    /** The key of the object. / 对象的键。 */
    var key:String;
    /** The new version hash after the write. / 写入后的新版本哈希。 */
    var version:String;
    /** The ID of the user who owns the object. / 拥有对象的用户 ID。 */
    var userId:String;
}

/** A list of storage object acknowledgements. / 存储对象确认信息的列表。 */
typedef NStorageObjectAcks = Array<NStorageObjectAck>;
