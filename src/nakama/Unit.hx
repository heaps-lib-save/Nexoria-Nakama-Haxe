package nakama;

/**
 * Unit type for Promise\<Unit\> when no meaningful value is returned.
 * Haxe does not support Void as a type parameter, so Unit fills that role.
 *
 * 当 Promise 不需要返回有意义的值时使用的 Unit 类型。
 * Haxe 不支持 Void 作为类型参数，因此使用 Unit 代替。
 */
abstract Unit(Dynamic) from Dynamic to Dynamic {}
