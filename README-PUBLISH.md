# cloudflare-warp-toolkit

> 零账号、免费的 Cloudflare WARP（usque / MASQUE over QUIC）客户端工具包，
> 附 5 平台预编译二进制、一键启动脚本（Windows / Linux / macOS）与排障手册。
> 实测于 2026-11 中国大陆网络。

## 这是什么

用 Cloudflare 面向公众提供的免费 WARP 服务（1.1.1.1 App 同款）搭建本地代理：
- 不注册账号、不用信用卡、不需要自己的服务器；
- 首次运行会自动注册一个**属于你自己的**匿名免费设备（2 秒，无邮箱/卡）；
- 预置 5 平台 usque v4.2.1 二进制，解决"翻墙前无法下载翻墙工具"的死循环。

## 快速开始

- Windows：双击 `start-warp.bat`，按提示操作，用 `verify.bat` 自检。
- Linux / macOS：`chmod +x bin/usque-* start-warp.sh && ./start-warp.sh`（`-d` 后台）。
- 详细原理、接入 Clash、限制、排障见 `README.md`；深度排障与实战记录见 `docs/`。

## 端口

| 端口 | 类型 |
|---|---|
| `127.0.0.1:10809` | HTTP 代理 |
| `127.0.0.1:10808` | SOCKS5 代理 |

## 关键提醒

- **永远用默认 QUIC/HTTP3，绝不要加 `--http2`**（该路径依赖被墙的 cloudflareaccess.com）。
- **分享前删掉 `warp.json` 和 `warp.log`**：它们是本机设备凭据；本发布包已不含该文件，对方首跑会自动注册自己的设备。
- 合规：大陆使用此类工具属灰色地带，风险自担；本工具包仅连接 Cloudflare 公开免费服务，不绕过任何付费门槛。

## 目录

- `bin/` — 5 平台 usque v4.2.1 二进制（校验和见 `SHA256SUMS.txt`）
- `start-warp.*` / `stop-warp.*` / `register.bat` / `verify.bat` — 一键脚本
- `config/clash-chain.yaml` — 接入 Clash 做国内直连分流的参考配置
- `README.md` / `AGENT.md` — 使用说明 / 给 AI 的复现手册
- `docs/代理拓扑与故障手册.md` — 11 天实战的完整排障与变更记录
- `docs/项目总结报告.md` — 全项目总结

## 图形化对比 & 致谢 & ⭐

完整对比表、带宽实测条形图，以及所有开源项目/文章的**原链接与 @致谢**，见 [README.md](README.md) 第 9、10 节。
核心依赖：[@Diniboy1123/usque](https://github.com/Diniboy1123/usque)、
[@GeorgeXie2333/usque-app](https://github.com/GeorgeXie2333/usque-app)、
[@CrisRain/Lumina](https://github.com/CrisRain/Lumina)、[Cloudflare WARP](https://1.1.1.1)。

**如果这个项目帮到了你，请在右上角点一个 ⭐ Star —— 这是我继续维护的最大动力。🙏**

## 许可与出处

- 客户端 [usque](https://github.com/Diniboy1123/usque)（MIT）
- Cloudflare WARP：<https://1.1.1.1>
