const { execFileSync, spawn } = require("node:child_process");
const { mkdtempSync, readFileSync, rmSync } = require("node:fs");
const { createServer } = require("node:http");
const { tmpdir } = require("node:os");
const { join, resolve } = require("node:path");

const chrome = process.argv[2];
if (!chrome) {
    console.error("用法：node test/browser-regression.cjs <Chrome 或 Chromium 可执行文件>");
    process.exit(2);
}

const page = `<!doctype html><meta charset="utf-8"><body>
<script>
    const reports = new MutationObserver(() => {
        const result = document.body.textContent.trim();
        if (!result.startsWith("SDK_REGRESSION_")) return;
        reports.disconnect();
        fetch("/result", { method: "POST", body: result });
    });
    reports.observe(document.body, { childList: true });
</script><script src="/regression.js"></script></body>`;

async function bodyOf(request) {
    let body = "";
    request.setEncoding("utf8");
    for await (const chunk of request) body += chunk;
    return body;
}

async function run(directory) {
    const script = join(directory, "regression.js");
    execFileSync("haxe", ["-cp", "src", "-cp", "test", "-main", "SdkRegression", "-js", script], {
        cwd: resolve(__dirname, ".."),
        stdio: "inherit",
    });
    const scriptBytes = readFileSync(script);
    let browser;
    let deadline;
    const server = createServer();
    const result = await new Promise((complete, reject) => {
        server.on("request", async (request, response) => {
            try {
                const url = new URL(request.url, "http://localhost");
                switch (url.pathname) {
                    case "/":
                        response.setHeader("Content-Type", "text/html; charset=utf-8");
                        response.end(page);
                        break;
                    case "/regression.js":
                        response.setHeader("Content-Type", "text/javascript; charset=utf-8");
                        response.end(scriptBytes);
                        break;
                    case "/regression-wire":
                        response.end(JSON.stringify({
                            method: request.method,
                            header: request.headers["x-nexoria-regression"],
                            player: url.searchParams.get("player"),
                            body: await bodyOf(request),
                        }));
                        break;
                    case "/v2/account/authenticate/device": {
                        const device = JSON.parse(await bodyOf(request));
                        switch (device.id) {
                            case "empty-response": response.end(); break;
                            case "invalid-response": response.end("{invalid-json"); break;
                            case "invalid-token": response.end('{"token":"invalid"}'); break;
                            case "closed-connection": request.socket.destroy(); break;
                            case "expired-token": response.end('{"token":"e30.eyJleHAiOjF9.fixture"}'); break;
                            default: response.writeHead(400).end();
                        }
                        break;
                    }
                    case "/result": {
                        const message = await bodyOf(request);
                        response.end();
                        complete(message);
                        break;
                    }
                    default:
                        response.writeHead(404).end();
                }
            } catch (error) {
                response.writeHead(500).end();
                reject(error);
            }
        });
        server.once("error", reject);
        deadline = setTimeout(() => reject(new Error("浏览器回归测试等待超时")), 15000);
        server.listen(0, "127.0.0.1", () => {
            browser = spawn(chrome, [
                "--headless", "--no-first-run", "--no-default-browser-check",
                `--user-data-dir=${join(directory, "profile")}`,
                `http://127.0.0.1:${server.address().port}/`,
            ], { stdio: "ignore", windowsHide: true });
            browser.once("error", reject);
            browser.once("exit", code => reject(new Error(`浏览器提前退出，退出码 ${code}`)));
        });
    }).finally(async () => {
        clearTimeout(deadline);
        server.close();
        server.closeAllConnections?.();
        if (browser?.pid && browser.exitCode === null && browser.signalCode === null) {
            await new Promise(resolveExit => {
                browser.once("exit", resolveExit);
                browser.kill();
            });
        }
    });
    if (result !== "SDK_REGRESSION_PASS") throw new Error(result);
    console.log(result);
}

const directory = mkdtempSync(join(tmpdir(), "nakama-sdk-regression-"));
run(directory).catch(error => {
    console.error(error.message);
    process.exitCode = 1;
}).finally(() => {
    rmSync(directory, { recursive: true, force: true, maxRetries: 5, retryDelay: 100 });
});
