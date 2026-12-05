# Nakama Haxe SDK

[Haxe](https://haxe.org/) client SDK for [Nakama](https://heroiclabs.com/nakama/) game server. Supports REST API and real-time WebSocket communication.

Nakama Haxe 客户端 SDK，支持 REST API 和实时 WebSocket 通信。

## Features / 功能

- **Full REST API** — authenticate, link/unlink, friends, groups, leaderboards, tournaments, matches, notifications, storage, RPC
- **Real-time WebSocket** — chat channels, matches, matchmaker, parties, status, stream data
- **Cross-platform / 跨平台** — HashLink (HL), C++ (CPP), JavaScript (JS), Neko
- **Non-blocking I/O** — tick-based event loop compatible with game engines / 基于 tick 的事件循环，与游戏引擎兼容
- **Promise + Callback** — dual async patterns / 双异步模式

## Requirements / 要求

- Haxe 4.3+
- Nakama Server 3.x (REST v2 API)

## Installation / 安装Storage

```bash
haxelib git nakama-haxe https://github.com/MaoPou/nakama-haxe.git
```

## Quick Start / 快速开始

[Read 中文](https://github.com/heaps-lib-save/Rhythm-Versa-Nakama-Haxe/blob/main/README_CN.md) | [Read English](https://github.com/heaps-lib-save/Rhythm-Versa-Nakama-Haxe/blob/main/README_EN.md)


## Auth Methods / 认证方式

| Method | Description / 说明 |
|--------|-------------------|
| `authenticateDevice` | Device ID / 设备 ID |
| `authenticateEmail` | Email + password / 邮箱 + 密码 |
| `authenticateCustom` | Custom ID / 自定义 ID |
| `authenticateFacebook` | Facebook token |
| `authenticateGoogle` | Google token |
| `authenticateApple` | Apple token |
| `authenticateSteam` | Steam token |
| `authenticateGameCenter` | Game Center (iOS) |
| `authenticateRefresh` | Refresh session / 刷新会话 |

Each method has a callback variant and an `Async` variant returning `Promise<T>`.
每个方法都有 callback 版本和返回 `Promise<T>` 的 `Async` 版本。

## REST API Coverage / REST API 覆盖

| Category / 分类 | Operations / 操作 |
|-----------------|-------------------|
| **Account** | get, update, delete |
| **Users** | get |
| **Friends** | add, delete, block, list |
| **Groups** | create, delete, update, join, leave, list, manage users |
| **Leaderboards** | write, list, list around owner, delete |
| **Tournaments** | list, join, write record, list records |
| **Matches** | list |
| **Notifications** | list, delete |
| **Channel Messages** | list |
| **Storage** | read, write, list, delete |
| **RPC** | call server-side functions |

## Realtime API Coverage / 实时 API 覆盖

| Category / 分类 | Operations / 操作 |
|-----------------|-------------------|
| **Chat** | join, leave, send, update, remove |
| **Matches** | create, join, leave, send data |
| **Matchmaker** | add, remove |
| **Parties** | create, join, leave, close, data, manage |
| **Status** | follow, unfollow, update |
| **RPC** | call server functions |

## Platform Support / 平台支持

| Platform | Transport | Status |
|----------|-----------|--------|
| HashLink (HL) | `sys.net.Socket` | Supported |
| C++ (CPP) | `sys.net.Socket` | Supported |
| Neko | `sys.net.Socket` | Supported |
| JavaScript (JS) | Browser `WebSocket` | Supported |

浏览器端使用 `ClientFactory.createDefaultClient` 发送 REST 请求，跨域请求由服务端配置 CORS。设备认证遇到连接失败、空响应或无效的会话响应时，通过失败回调返回错误。访问令牌和刷新令牌分别用各自的 `exp` 判断过期。

实时连接的 `connectAsync` 在 WebSocket 打开后完成，握手失败会返回错误。对于等待服务端响应的实时请求，发送失败或收到响应前断线时会返回错误。

## 运行回归测试

以下测试在本机运行，无需启动 Nakama。浏览器测试需要 Node.js 18+ 和 Chrome 或 Chromium。

```sh
haxe -cp src -cp test -main SdkRegression --interp
node test/browser-regression.cjs "/path/to/chrome"
```

## License / 许可证

Apache 2.0 — Ported from [nakama-cpp](https://github.com/heroiclabs/nakama-cpp) v2.9.0
