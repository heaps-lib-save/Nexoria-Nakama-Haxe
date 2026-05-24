package nakama.data;

/**
 * A list of storage objects with a pagination cursor.
 * 存储对象列表，包含分页游标。
 */
typedef NStorageObjectList = {
    /** The array of storage objects. / 存储对象的数组。 */
    var objects:Array<NStorageObject>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}

/** A list of storage objects returned from read requests. / 从读取请求返回的存储对象列表。 */
typedef NStorageObjects = Array<NStorageObject>;
