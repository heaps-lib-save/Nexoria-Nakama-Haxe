package nakama.transport;

import haxe.io.Bytes;
import haxe.io.BytesOutput;

/**
 * WebSocket frame encoding/decoding per RFC 6455.
 * Client-to-server frames MUST be masked. Server-to-client frames are NOT masked.
 * Provides helpers for creating ping, pong, text, binary, and close frames
 * as well as generating handshake keys.
 *
 * 按照 RFC 6455 实现的 WebSocket 帧编码/解码。
 * 客户端到服务器的帧必须被掩码。服务器到客户端的帧不需要掩码。
 * 提供创建 ping、pong、text、binary 和 close 帧的辅助方法，
 * 以及生成握手密钥的工具方法。
 */
class WebSocketFrame {
    // Opcodes / 操作码
    /** Continuation frame opcode. / 继续帧操作码。 */
    public static inline var OP_CONTINUATION:Int = 0x0;
    /** Text frame opcode. / 文本帧操作码。 */
    public static inline var OP_TEXT:Int          = 0x1;
    /** Binary frame opcode. / 二进制帧操作码。 */
    public static inline var OP_BINARY:Int        = 0x2;
    /** Close frame opcode. / 关闭帧操作码。 */
    public static inline var OP_CLOSE:Int         = 0x8;
    /** Ping frame opcode. / Ping 帧操作码。 */
    public static inline var OP_PING:Int          = 0x9;
    /** Pong frame opcode. / Pong 帧操作码。 */
    public static inline var OP_PONG:Int          = 0xA;

    /**
     * Encode a WebSocket frame for sending (client to server, masked by default).
     * Returns the complete frame as Bytes.
     *
     * 编码 WebSocket 帧用于发送（客户端到服务器，默认掩码）。
     * 返回完整的帧字节数据。
     */
    public static function encodeFrame(opcode:Int, payload:Bytes, mask:Bool):Bytes {
        var out = new BytesOutput();
        out.bigEndian = true;

        // Byte 0: FIN (0x80) | opcode (0x0F)
        // 字节 0：FIN (0x80) | 操作码 (0x0F)
        out.writeByte(0x80 | (opcode & 0x0F));

        // Byte 1+: MASK bit + payload length
        // 字节 1+：掩码位 + 载荷长度
        var len = payload.length;
        var maskBit:Int = mask ? 0x80 : 0x00;

        if (len < 126) {
            out.writeByte(maskBit | len);
        } else if (len <= 0xFFFF) {
            out.writeByte(maskBit | 126);
            out.writeUInt16(len);
        } else {
            out.writeByte(maskBit | 127);
            writeUInt64(out, len);
        }

        if (mask) {
            // Generate 4-byte masking key (random)
            // 生成 4 字节掩码密钥（随机）
            var maskKey = Bytes.alloc(4);
            for (i in 0...4) {
                maskKey.set(i, Std.random(256));
            }
            out.writeBytes(maskKey, 0, 4);

            // Apply mask to payload
            // 对载荷应用掩码
            var masked = Bytes.alloc(len);
            for (i in 0...len) {
                masked.set(i, payload.get(i) ^ maskKey.get(i % 4));
            }
            out.writeBytes(masked, 0, len);
        } else {
            out.writeBytes(payload, 0, len);
        }

        return out.getBytes();
    }

    /**
     * Attempt to decode a WebSocket frame header from the read buffer.
     * Returns {opcode, payloadLen, isMasked, isFin, headerLen, maskKey} or null if more data is needed.
     *
     * 尝试从读取缓冲区解码 WebSocket 帧头。
     * 返回 {opcode, payloadLen, isMasked, isFin, headerLen, maskKey}，
     * 如果数据不足则返回 null。
     */
    public static function decodeFrameHeader(data:Bytes, offset:Int):Null<{opcode:Int, payloadLen:Int, isMasked:Bool, isFin:Bool, headerLen:Int, maskKey:Null<Bytes>}> {
        if (data.length - offset < 2) return null;

        var pos = offset;
        var b0 = data.get(pos++);
        var isFin = (b0 & 0x80) != 0;
        var opcode = b0 & 0x0F;

        var b1 = data.get(pos++);
        var isMasked = (b1 & 0x80) != 0;
        var payloadLen:Int = b1 & 0x7F;

        if (payloadLen == 126) {
            if (data.length - pos < 2) return null;
            payloadLen = (data.get(pos) << 8) | data.get(pos + 1);
            pos += 2;
        } else if (payloadLen == 127) {
            if (data.length - pos < 8) return null;
            var hi:Int = 0;
            var lo:Int = 0;
            for (i in 0...4) {
                hi = (hi << 8) | data.get(pos++);
            }
            for (i in 0...4) {
                lo = (lo << 8) | data.get(pos++);
            }
            // For payload > 2^31, cap at max Int for safety.
            // 对于大于 2^31 的载荷，为安全起见限制为最大 Int 值。
            if (hi > 0) {
                payloadLen = 0x7FFFFFFF;
            } else {
                payloadLen = lo;
            }
        }

        var maskKey:Null<Bytes> = null;
        if (isMasked) {
            if (data.length - pos < 4) return null;
            maskKey = data.sub(pos, 4);
            pos += 4;
        }

        var headerLen = pos - offset;
        return {opcode: opcode, payloadLen: payloadLen, isMasked: isMasked, isFin: isFin, headerLen: headerLen, maskKey: maskKey};
    }

    /**
     * Unmask payload data using the given masking key.
     * 使用给定的掩码密钥对载荷数据进行解掩码。
     */
    public static function unmask(payload:Bytes, maskKey:Bytes, payloadOffset:Int, len:Int):Bytes {
        var result = Bytes.alloc(len);
        for (i in 0...len) {
            result.set(i, payload.get(payloadOffset + i) ^ maskKey.get(i % 4));
        }
        return result;
    }

    /**
     * Write a 64-bit unsigned integer to the output stream (big-endian).
     * 将 64 位无符号整数写入输出流（大端序）。
     */
    static function writeUInt64(out:BytesOutput, value:Int):Void {
        // High 4 bytes (always 0 for our use case)
        // 高 4 字节（在目前用例中始终为 0）
        out.writeByte(0);
        out.writeByte(0);
        out.writeByte(0);
        out.writeByte(0);
        // Low 4 bytes / 低 4 字节
        out.writeByte((value >> 24) & 0xFF);
        out.writeByte((value >> 16) & 0xFF);
        out.writeByte((value >> 8) & 0xFF);
        out.writeByte(value & 0xFF);
    }

    /**
     * Generate a random WebSocket key for the handshake (16 bytes, base64 encoded).
     * 生成用于握手的随机 WebSocket 密钥（16 字节，Base64 编码）。
     */
    public static function generateWebSocketKey():String {
        var bytes = Bytes.alloc(16);
        for (i in 0...16) {
            bytes.set(i, Std.random(256));
        }
        return haxe.crypto.Base64.encode(bytes);
    }

    /**
     * Compute the expected Sec-WebSocket-Accept value for handshake validation.
     * Concatenates the key with the magic GUID and hashes with SHA-1, then Base64-encodes.
     *
     * 计算用于握手验证的 Sec-WebSocket-Accept 期望值。
     * 将密钥与魔法 GUID 拼接后进行 SHA-1 哈希，再 Base64 编码。
     */
    public static function computeAcceptKey(key:String):String {
        var magic = key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";
        var sha1Bytes = haxe.crypto.Sha1.make(Bytes.ofString(magic));
        return haxe.crypto.Base64.encode(sha1Bytes);
    }

    /**
     * Create a close frame with the given status code and reason string.
     * 创建带有指定状态码和原因字符串的关闭帧。
     */
    public static function createCloseFrame(code:Int, reason:String):Bytes {
        var payload = Bytes.alloc(2 + reason.length);
        payload.set(0, (code >> 8) & 0xFF);
        payload.set(1, code & 0xFF);
        for (i in 0...reason.length) {
            payload.set(2 + i, StringTools.fastCodeAt(reason, i));
        }
        return encodeFrame(OP_CLOSE, payload, true);
    }

    /**
     * Create a ping frame with an empty payload.
     * 创建空载荷的 ping 帧。
     */
    public static function createPingFrame():Bytes {
        return encodeFrame(OP_PING, Bytes.alloc(0), true);
    }

    /**
     * Create a pong frame echoing the given payload.
     * 创建包含给定载荷的 pong 帧。
     */
    public static function createPongFrame(payload:Bytes):Bytes {
        return encodeFrame(OP_PONG, payload, true);
    }

    /**
     * Create a text frame from a string.
     * 从字符串创建文本帧。
     */
    public static function createTextFrame(text:String):Bytes {
        var payload = Bytes.ofString(text);
        return encodeFrame(OP_TEXT, payload, true);
    }

    /**
     * Create a binary frame from raw bytes.
     * 从原始字节创建二进制帧。
     */
    public static function createBinaryFrame(data:Bytes):Bytes {
        return encodeFrame(OP_BINARY, data, true);
    }
}
