# WARP —— 零成本科学上网方案（免费自建 · 可直接复现）

> **一句话**：不用账号、不用信用卡、不用自己的服务器，用 Cloudflare 免费的 WARP 服务，
> 通过 **QUIC/HTTP3** 隧道翻墙。本文件夹是自包含的成品方案，换任何一台机器都能照着重做一遍。
>
> 实测于 2026-11，中国大陆电信网络。Google / YouTube / X / GitHub / Telegram / Discord /
> OpenAI 等全部可用；实测下载 2.2 MB/s，连续测试零掉线。

---

## 0. 这个文件夹是什么

别人（人或 AI）拿到这整个文件夹，**不需要联网下载任何东西**，直接就能跑起来。
关键设计：

- `bin/` 里**预置了 5 个平台的客户端**，解决了"新机器想下载工具却需要先翻墙"的死循环。
- **包内不含任何可用凭据**。首次运行会自动为你注册一个全新的免费 WARP 设备（2 秒，无需邮箱/卡）。
  —— 多人共用一份凭据会被 Cloudflare 限流，所以每台机器各注册各的。

```
WARP/
├─ README.md                 本文件（给人看的总说明）
├─ AGENT.md                  给 AI 的执行手册（把文件夹丢给 AI 时让它照这个做）
├─ SHA256SUMS.txt            全部文件校验值（核对完整性）
├─ start-warp.bat            Windows：一键启动（首跑自动注册）
├─ stop-warp.bat             Windows：停止
├─ verify.bat                Windows：自检是否成功
├─ register.bat              Windows：手动重新注册设备
├─ start-warp.sh             Linux / macOS：一键启动（自动选平台二进制）
├─ stop-warp.sh              Linux / macOS：停止
├─ bin/
│  ├─ usque-windows-amd64.exe
│  ├─ usque-linux_amd64
│  ├─ usque-linux_arm64
│  ├─ usque-darwin_amd64        (Intel Mac)
│  └─ usque-darwin_arm64        (Apple Silicon M1/M2/M3/M4)
└─ config/
   └─ clash-chain.yaml         进阶：接进 Clash 做"国内直连+国外走WARP"分流的参考配置
```

运行后会产生（不在包里，属正常）：`warp.json`（你的设备凭据）、`warp.log`（sh 脚本日志）。

---

## 1. 快速开始

### Windows（Win 10 / 11，64 位）
1. 双击 **`start-warp.bat`**。第一次会自动注册一个免费设备，然后启动。
2. 会弹出两个最小化的 `usque` 黑窗口——**保持开着**，关掉就断。
3. 浏览器 / 系统代理填：`HTTP  127.0.0.1:10809`
4. 想确认成功，双击 **`verify.bat`**（看到 google=204 等就成了）。
5. 不用了运行 **`stop-warp.bat`**，或直接关那两个黑窗口。

启动后本机有两个出口：

| 端口 | 类型 | 用在哪 |
|---|---|---|
| `127.0.0.1:10809` | HTTP 代理 | 浏览器、系统代理、大部分图形软件 |
| `127.0.0.1:10808` | SOCKS5 代理 | 命令行、程序、接进 Clash |

命令行临时用：
```bat
set HTTP_PROXY=http://127.0.0.1:10809
set HTTPS_PROXY=http://127.0.0.1:10809
```

### Linux / macOS
```bash
cd WARP
chmod +x bin/usque-* start-warp.sh stop-warp.sh    # 首次
./start-warp.sh            # 前台，Ctrl-C 停
./start-warp.sh -d         # 后台运行（日志 warp.log）
```
脚本会按 `uname` 自动挑对二进制；`bin/` 里没有的话（例如小众架构）它会尝试联网下载。

---

## 2. 完整复现步骤（不用本包，从头手工做）

即使没有这个文件夹，任何机器 5 分钟也能搭起来——原理如下：

1. **下载 usque**（开源 MASQUE/WARP 客户端）：
   <https://github.com/Diniboy1123/usque/releases> → 选对应平台 zip，解压出 `usque`。
   - 校验：本包内置的 windows-amd64 `SHA256=122f2e40…7e91`，版本 v4.2.1。
2. **注册一个免费设备**（这一步连的是 `api.cloudflareclient.com`，大陆直连可达）：
   ```bash
   usque register -c warp.json --accept-tos --name mypc
   ```
3. **起隧道**（务必默认 QUIC/HTTP3，见第 4 节为何不能用 HTTP/2）：
   ```bash
   usque socks      -c warp.json -b 127.0.0.1 -p 10808 --always-reconnect
   usque http-proxy -c warp.json -b 127.0.0.1 -p 10809
   ```
4. 把代理指向 `127.0.0.1:10809`（HTTP）或 `10808`（SOCKS5）即可。

---

## 3. 接入已有 Clash / V2rayN（可选）

想保留原有节点、只把 WARP 当兜底线路：在 Clash 配置里加一条 socks5 代理指向本包端口。
见 `config/clash-chain.yaml`，核心是这段：
```yaml
proxies:
  - name: WARP
    type: socks5
    server: 127.0.0.1
    port: 10808       # SOCKS5
    udp: true
```
规则里用 `GEOSITE,cn,DIRECT` + `GEOIP,CN,DIRECT` 让国内直连、其余走 WARP。
（前提：`start-warp` 已开着；分流实测国内 baidu 55ms、国外站全 200。）

---

## 3.5 本机现状：WARP 已成为系统主出口（2026-11-21 集成完毕）

上面第 3 节讲的是"怎么接进 Clash"的通用做法。本台机器**已经集成完成**，且接的不是
Clash Verge 的 GUI，而是每日节点维护体系所用的 7890 mihomo 内核（这才是本机真实流量路径）：

- 出口模型：`系统代理/DSH env -> 7897 桥 -> 7890 mihomo -> WARP-Auto(fallback) -> 首选 WARP，
  兜底 = 每日维护的免费节点组`。qoder.cn / opencode.ai 仍在 7897 层强制直连（免费模型车道，未受影响）。
- 实测：经 7897 出口 = Cloudflare `2a09:bac1:...`，`colo=LAX`；20MB 下载 **1.21 MB/s**（免费节点 83 KB/s）。
- 自愈：WARP 挂掉时 7897 不崩，自动降级用免费节点；`ensure_bridge.ps1`（每 10 分钟）会拉起 usque，
  回切 WARP 约需 2-4 分钟（隧道惰性建连，冷启动头几次健康检查会失败，属正常）。
- 每日维护钩子已固化：`finalize.sh`(生成配置后自动重注入) / `deploy_daily.sh`(重启后强制选回 WARP-Auto) /
  `ensure_bridge.ps1`(保活 usque)。注入器 `vpn/warp_inject.awk` 自带幂等，防止重名代理导致内核拒绝启动。
- 回退：删除上述三处带 `WARP-...-V1` 标记的块，并还原
  `vpn/backup-warp-integration-20261121-205140/config.yaml`。
  详见 `vpn/代理拓扑与故障手册.md` 末尾「三次变更」章节。

### 3.5.1 2026-11-29 最新状态（本机已升级，供参考）

本机后续又做了两次升级，以下变化不影响上面"从头复现"的步骤：

- **隧道进程换成 Usque App（GUI）**：命令行 `usque-windows-amd64.exe` 已切换到
  [usque-app](https://github.com/GeorgeXie2333/usque-app) v0.3.5（Flutter GUI + Rust/quiche 引擎），
  只替换隧道进程；10808/10809 端口、7897 桥、mihomo、qoder 直连均原样保留。
  关键设置：`transport=http3`（默认 auto 会回退 H2，此环境只有 160-230KB/s）、
  `data_plane=connect_ip`、`congestion_control=bbr`(BBRv2)、`mtu=1420`。
- **看门狗升级**：从 10 分钟巡检改为 **2 分钟**，新增隧道健康检查
  （实测 google/generate_204），连续失败会同时重启两个后端（10808/10809），自愈已实测生效。
  实测 bbr3(BBRv3) 无收益已回退；L4 数据面实测慢 5-8 倍已回退；DNS 污染只能在隧道内绕过（本机无解）。
- 当前出口：Cloudflare `104.28.213.171 colo=LAX`，双后端 204 正常。

完整的迁移/排障过程见 `docs/代理拓扑与故障手册.md` 末尾数章。

**给别的机器复现时不需要这一步** —— 本节的集成是这台机器特有的维护体系对接。
## 4. 为什么是 QUIC，不是 HTTP/2（本方案最重要的技术点）

WARP 客户端连 Cloudflare 有两条路，**在大陆只有一条通**：

- ❌ **HTTP/2 模式**（加 `--http2` 参数）：隧道能握手，但**完全不载流**，所有网站超时。
  实测日志：`Failed to dial connect-ip over HTTP/2 … dial tcp … 连接超时`。
  根因：这条路径要连 `cloudflareaccess.com` 完成 connect-ip 鉴权，**该域名被墙**。
  → 网上大量"WARP 已死/连不通"的教程，就是卡在 HTTP/2 上。
- ✅ **QUIC / HTTP/3 模式**（默认，不加参数）：走 `162.159.x.x:443`，
  实测 `Connected to MASQUE server`，Google 立刻返回 204。**GFW 未封这条。**

**结论：永远用默认（QUIC），绝不要加 `--http2`。** 本包的脚本已确保这一点。

---

## 5. 实测数据（中国大陆电信，2026-11）

| 测试项 | 结果 |
|---|---|
| 注册握手 | `api.cloudflareclient.com` 直连可达，约 2 秒 |
| Google / YouTube / X / GitHub / Telegram / Discord / Wikipedia / Reddit / OpenAI / Gemini | **全部 200/204** |
| 稳定性 | 连续 24 次交替请求 **零失败** |
| 下载速度 | 31 MB GitHub release = **1.38 MB/s**；20 MB = **2.24 MB/s** |
| 出口 IP | Cloudflare（AS13335），本例被标记 `loc=CN`（广州）/ colo=LAX |
| 对照（某免费 SS 节点） | 同机测仅 83 KB/s，31 MB 直接超时中断 |

---

## 6. 必须知道的限制（都是实测，不是推测）

1. **Claude 不可用** —— 返回 `App unavailable in region`。Anthropic 主动封锁整段 Cloudflare IP。
   需要 Claude → 只能用付费机场或自建 VPS。
2. **ChatGPT 网页可开(200)，但 API 端点 403；Netflix / Medium 403** ——
   因为出口被标记成中国 IP，这类站点对"中国 IP + 数据中心 ASN"做风控。
   **别用重要账号赌它**（可能触发验证/限流/封号）。OpenAI 网页与 API 是两套策略。
3. **偶发丢包** —— 隧道日志会打印 `Martian packet dropped with loopback source address`
   （usque 的 gVisor 栈丢弃源地址异常的包）。网页浏览无感，超大文件偶尔重连。
4. **这是免费方案的天花板** —— WARP 是公共服务，Cloudflare 可随时改、GFW 可随时封 QUIC/443。
   它无法像自建 VPS 那样"可预期"。够用，但别把它当企业级专线。
5. **合规** —— 在大陆使用此类工具属灰色地带，风险自担。WARP 本身是 Cloudflare 面向公众的
   免费服务（1.1.1.1 App 同款），本方案只是用开源客户端连接它，不绕任何付费门槛。

---

## 7. 凭据与安全

- `warp.json` = 这台机器的 WARP 私钥 + access token（一个匿名设备身份）。
  **它是首次运行时自动生成的，不属于方案包本身。**
- ⚠️ **把这个文件夹发给别人之前，先删掉 `warp.json`**（和 `warp.log`）。
  对方首次运行 `start-warp` 会自动注册**属于他自己的**设备。
  原因：多人共用同一个 WARP 设备身份会被 Cloudflare 限流，隧道会变卡甚至被踢。
  `SHA256SUMS.txt` 里**故意不包含** `warp.json` —— 校验清单列出的就是"应该被分享的内容"。
- 泄露 `warp.json` 的后果有限（别人冒充你的匿名设备连 WARP），不涉及你的真实身份或任何账号；
  但仍不要上传到 GitHub 等公开处。
- 丢了 / 想换干净设备：运行 `register.bat`（或直接 `usque register -c warp.json --accept-tos`）。

---

## 8. 故障排查

| 现象 | 原因 / 解决 |
|---|---|
| 所有站 `000`，日志有 `Failed to dial … cloudflareaccess.com` | 误用了 `--http2`。改用默认 QUIC（重跑脚本） |
| `register` 失败 | 注册域名需直连可达；若你已挂别的代理，**临时关掉全局代理**再注册（本方案注册不需要梯子） |
| 端口被占 | 改脚本里的 `-p` 端口；或 `stop-warp` 后重启 |
| 防火墙弹窗 | 允许 `usque` 联网（它只需访问 Cloudflare 443/UDP） |
| 想彻底验证 | 运行 `verify.bat`，看 google/youtube 是否 200/204 |

---

## 9. 图形化对比：四种免费路线 & 三种客户端

### 9.1 四条免费路线（实测裁决，2026-11）

| 路线 | 零账号 | 需信用卡 | 大陆可用性 | 结论 |
|---|:---:|:---:|:---:|---|
| **Cloudflare WARP (QUIC)** | ✅ | ❌ | ✅ 通 | 🏆 **本方案采用** |
| Oracle Cloud ARM 免费层 | ❌ | ✅ | ✅ | 2026 缩水为 2核12G、抢机难，放弃 |
| Cloudflare Workers 反代 | ✅ | ❌ | ⚠️ | 违反 ToS，2024-12 起封禁代理 |
| Fly / Railway 免费层 | ❌ | ✅ | ❌ | 免费层已废止 |

### 9.2 三种客户端横评（本机实测）

| 客户端 | 界面 | 拥塞控制 | 自动重连/自愈 | 实测带宽 |
|---|:---:|:---:|:---:|:---:|
| **usque CLI**（本包 `bin/`） | 命令行 | reno（quic-go） | 靠外部看门狗 | ~3.0 MB/s |
| **Usque App** | Flutter GUI | **BBRv2 / BBRv3** | 内置断线重连+通知 | ~0.9 MB/s（强制 H3） |
| Lumina 面板 | Web | 依赖后端 | 多节点统一管理 | 需 Docker/Linux |

### 9.3 带宽实测条形图（本机，越大越快）

```
命令行 usque (quic-go, 隧道)   ████████████████████  ~3.00 MB/s
Usque App  (H3 + BBR)          ██████                ~0.92 MB/s
Usque App  (auto→H2 回退)      ██                    ~0.20 MB/s
某免费 SS 节点                 ▌                     ~0.08 MB/s
                               0        1        2        3 MB/s
```

> 解读：默认 `auto` 传输会回退到 HTTP/2，此路径在本环境严重劣化；
> 强制 `http3` 后提速约 4 倍。代价是 GUI 版用 quiche 引擎，峰值仍低于命令行 quic-go。

---

## 10. 致谢与资源（原链接 + @）

本方案站在以下开源项目与文档的肩膀上，特此致谢：

- **[@Diniboy1123](https://github.com/Diniboy1123)** — [usque](https://github.com/Diniboy1123/usque)（MIT），
  本包内置的 MASQUE/WARP 核心客户端；[Releases](https://github.com/Diniboy1123/usque/releases) /
  [官方文档](https://github.com/Diniboy1123/usque#readme)是本项目最重要的技术依据。
- **[@GeorgeXie2333](https://github.com/GeorgeXie2333)** — [usque-app](https://github.com/GeorgeXie2333/usque-app)（MIT），
  Flutter GUI 客户端，第 9 节图形化对比中的 BBRv2/BBRv3、内置自愈即来自它；
  [Releases](https://github.com/GeorgeXie2333/usque-app/releases) /
  [拥塞控制说明](https://github.com/GeorgeXie2333/usque-app/blob/v0.3.5/docs/congestion-control.md)。
- **[@CrisRain](https://github.com/CrisRain)** — [Lumina](https://github.com/CrisRain/Lumina)（MIT），
  usque/official 双后端 Web 管理面板，启发了多节点统一管理的设计。
- **[Cloudflare](https://www.cloudflare.com/)** — [WARP / 1.1.1.1](https://1.1.1.1) 免费服务与
  [WARP Client 文档](https://developers.cloudflare.com/warp-client/get-started/)；本方案仅用开源客户端连接其公开免费服务。
- **[Hiddify](https://github.com/hiddify)** — [WARP MASQUE 文档](https://hiddify.com)，关于端口与端点的实用参考。
- **[quic-go](https://github.com/quic-go/quic-go)** — QUIC 协议栈，其拥塞控制实现与
  [BBR issue #4565](https://github.com/quic-go/quic-go/issues/4565) 解释了"初始速度慢"的根因。
- **[Cloudflare 社区](https://community.cloudflare.com/)** —
  [WARP 周期断连讨论](https://community.cloudflare.com/t/cloudflare-warp-recurring-tunnel-disconnects-every-40-45-seconds/927741)，
  帮助定位隧道假死（H3_NO_ERROR）问题。
- **[DeepWiki](https://deepwiki.com/)** — [usque HTTP Proxy Mode](https://deepwiki.com/Diniboy1123/usque)，
  关于 HTTP 后端的排障线索。

本 README、脚本与打包由 AI 于 2026-11 实测整理；文件完整性见 `SHA256SUMS.txt`。

---

## ⭐ 如果这个项目帮到了你

如果这套工具包帮你省下了折腾的时间，麻烦在右上角点一个 **⭐ Star** ——
这是对我（和上面所有开源作者）最大的鼓励，也能让更多人看到这个零成本方案。

**你的一个 ⭐，就是我继续维护和更新的动力。谢谢！** 🙏
