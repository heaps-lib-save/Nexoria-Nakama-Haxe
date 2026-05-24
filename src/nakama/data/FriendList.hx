package nakama.data;

import nakama.data.Friend.NFriend;

/**
 * A list of friends with a pagination cursor.
 * 好友列表，包含分页游标。
 */
typedef NFriendList = {
    /** The array of friends. / 好友的数组。 */
    var friends:Array<NFriend>;
    /** A cursor for fetching the next page of results. / 获取下一页结果的游标。 */
    var cursor:String;
}
