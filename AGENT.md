# AGENT.md — 给 AI 的执行手册

> 用途：当用户把这个 `WARP` 文件夹丢给你（任何 AI 助手 / 自动化 agent），
> 你要做的**不是重新发明方案**，而是按本文把它在**当前这台机器**上跑起来并验证。
> 人类读者请看 `README.md`。

## 这个方案是什么（30 秒理解）

零成本科学上网：用开源客户端 `usque`（MIT）以 **MASQUE over QUIC/HTTP3** 连接
Cloudflare 免费 WARP 服务。不要账号、不要信用卡、不要自己的服务器。
`bin/` 已预置 5 个平台的二进制，**正常无需联网下载**。
每台机器首次运行会各自注册一个全新的免费 WARP 设备（凭据不随包分发）。

## 唯一必须遵守的铁律

**永远用默认（QUIC/HTTP3）模式，绝不要加 `--http2`。**
HTTP/2 路径依赖 `cloudflareaccess.com`（在大陆被墙），隧道能握手但 0 字节载流，
表现是"全部网站超时"。这是本方案最容易踩的坑，也是网上"WARP 已死"错觉的来源。

## 执行步骤

### 1. 识别平台，选择二进制
| `uname -s` / `uname -m` | 二进制 |
|---|---|
| Windows x64 | `bin/usque-windows-amd64.exe` |
| Linux x86_64 | `bin/usque-linux_amd64` |
| Linux aarch64 | `bin/usque-linux_arm64` |
| macOS Intel | `bin/usque-darwin_amd64` |
| macOS Apple Silicon | `bin/usque-darwin_arm64` |

非 Windows 先 `chmod +x bin/usque-*`。（macOS 首次运行可能被 Gatekeeper 拦：
`xattr -d com.apple.quarantine bin/usque-darwin_*`。）

### 2. 注册设备（若 `warp.json` 不存在）
```
# Windows（注意用原生路径，usque.exe 不认 MSYS 的 /tmp）
bin\usque-windows-amd64.exe register -c warp.json --accept-tos --name <主机名>

# Linux / macOS
./bin/usque-linux_amd64 register -c warp.json --accept-tos --name $(hostname -s)
```
- 期望输出：`Successful registration.` + `Config saved to warp.json`
- 注册连 `api.cloudflareclient.com:443`，**这一步不需要任何梯子**。
- 若当前环境已挂全局代理导致注册异常，临时清空 `HTTP_PROXY/HTTPS_PROXY/ALL_PROXY` 再注册。
- 约 2 秒完成。**不要在包里放别人的 `warp.json`**；每台机器自己注册。

### 3. 启动隧道（两个端口）
```
# Windows：直接双击 start-warp.bat；或命令行等价：
start /min bin\usque-windows-amd64.exe socks -c warp.json -b 127.0.0.1 -p 10808 --always-reconnect
start /min bin\usque-windows-amd64.exe http-proxy -c warp.json -b 127.0.0.1 -p 10809

# Linux / macOS：
./start-warp.sh          # 前台
./start-warp.sh -d       # 后台
```
端口约定：`10808 = SOCKS5`，`10809 = HTTP`。被占用就改 `-p`，并同步告知用户新端口。

### 4. 验证（必须做到，别只起进程就算成功）
```
curl -s -o /dev/null -m 20 -x http://127.0.0.1:10809 -w "%{http_code}\n" https://www.google.com/generate_204
curl -s -o /dev/null -m 20 -x http://127.0.0.1:10809 -w "%{http_code}\n" https://www.youtube.com
curl -s -m 20 -x http://127.0.0.1:10809 https://www.cloudflare.com/cdn-cgi/trace | grep -E '^(ip|colo|loc)='
```
判定标准：
- `204` / `200` → 成功。
- 出口 `ip=` 属于 Cloudflare（AS13335）→ 确认走的是 WARP。
- 全 `000` → 先看进程和端口是否 listen，再看日志有无 `cloudflareaccess.com` 字样（说明误用 HTTP/2）。
- SOCKS5 侧测试请用 `socks5h://`（要远端解析域名）。**不要用 `socks5://`**，
  也别对 Linux 用 `l4-socks` 子命令 —— `l4-socks` 不处理域名解析，域名请求会全 000（实测踩过）。

### 5. 告诉用户怎么接入
- 浏览器 / 系统代理：`HTTP 127.0.0.1:10809`
- 命令行：`export HTTPS_PROXY=http://127.0.0.1:10809`（Windows 用 `set`）
- 已有 Clash：加一条 socks5 代理指向 `127.0.0.1:10808`，参考 `config/clash-chain.yaml`

## 已知能力边界（不要向用户夸大）

| 服务 | 状态 |
|---|---|
| Google / YouTube / X / GitHub / Telegram / Discord / Wikipedia / Reddit / OpenAI 网页 / Gemini | ✅ 可用 |
| **Claude** | ❌ 不可用（Anthropic 封整段 Cloudflare IP，返回 `App unavailable in region`） |
| **ChatGPT API** (`api.openai.com`) | ❌ 403（网页 200 但 API 被风控；出口被标记 `loc=CN`） |
| Netflix / Medium | ❌ 403 |

若用户需要 Claude 或稳定的 GPT API，本方案做不到 → 应引导其走自建 VPS 或付费机场，
不要让用户拿重要账号冒险。大文件下载偶发断流（日志 `Martian packet dropped`），属已知特性，重试即可。

## 接入 mihomo / Clash 时的两条铁律（实测踩坑，务必遵守）

把 WARP 作为代理加进 mihomo 配置时，下面两点错了会导致**全网静默瘫痪**，而不是变慢：

1. **外网出口组用 `fallback`，不要用 `url-test`；成员里绝不能有 `DIRECT`。**
   `url-test` 按最低延迟选，而国内 `DIRECT` 测速只要 ~27ms，会永远赢过隧道（~163ms），
   于是所有国外流量走直连 → google/youtube/x/github 全 000。
   `fallback` 按声明顺序取首个可用，`["WARP", 其他代理...]` 天然实现"WARP 主用、其余兜底"。
2. **健康检查 URL 必须"只有翻墙才通"**，用 `https://www.google.com/generate_204`。
   **不要用 `gstatic.com/generate_204`** —— 它在国内直连也返回 204，会把"直连"骗成健康可用。
   另：`max-failed-times` 只对 `url-test` 生效，别往 `fallback` 上加。

补充：隧道偶发单次探测失败是正常的（实测 20 次约 1–5 次），把 `timeout` 放宽到 9000、
`interval` 180，否则 GUI 会显示 Error 并长期停在慢的兜底代理上（看起来像"WARP 很慢"，
实际 WARP 健康时比节点快 4 倍）。抖动源自"域名交隧道内解析"这条路径，与用哪台 DNS 无关
（换 DNS 实测无效）；真实流量经 mihomo 时由 fake-ip 先解析、只传 IP 给隧道，所以线上是稳的。

## 停止 / 卸载
```
stop-warp.bat            # Windows
./stop-warp.sh           # Linux/macOS
```
本方案不安装任何东西、不改系统服务、不写注册表（除用户自己设代理）。删掉整个文件夹即彻底卸载
（记得一并删除运行时生成的 `warp.json`）。

## 完整性
校验值见 `SHA256SUMS.txt`。若用户从别处拿到本包，先核对 `bin/usque-windows-amd64.exe` 的
`SHA256 = 122f2e40208e81bb814fcb4be4fbbbdc9246860f1f3784f72ae4512b97667e91`（v4.2.1），
不匹配就拒绝执行——这是别人唯一可能塞进恶意二进制的位置。

## 溯源
- usque v4.2.1（commit `6aa03fc97d12848dce34eedbd187fb1077b5d1ea`，MIT）
  <https://github.com/Diniboy1123/usque>
- Cloudflare WARP 免费服务 <https://1.1.1.1>
- 本方案与所有实测数据：2026-11 于中国大陆电信网络验证。
