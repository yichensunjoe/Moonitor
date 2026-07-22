# Moonitor

> macOS 菜单栏 + 桌面小组件，本地读取 [Kimi Code CLI](https://moonshotai.github.io/kimi-code/) 的会话数据，展示 token 用量、项目排行、工具 / Skill TOP、任务看板和羊毛进度。灵感来自 [codexU](https://github.com/shanggqm/codexU)，专为 Kimi Code 适配。

纯本地运行，不上传任何 usage / 会话 / 账户数据。

## 功能

- **菜单栏状态项**：实时显示今日 token 总量，点击切换主窗口
- **主窗口**（NavigationSplitView）：概览 / 项目排行 / 工具·Skill / 任务看板 / 羊毛进度 / 设置
- **概览**：今日·近 7 日·累计 token 卡片（未缓存输入 / 命中缓存 / 输出 细分）、近半年每日热力图、近 14 日趋势柱图、按模型汇总
- **项目排行**：按 workspace 汇总 token + 占比 + 最近活跃
- **工具 TOP / Skill TOP**：来自 `tool.call` 事件（Skill 取 `args.name`）
- **任务看板**：今日会话 + 后台任务 + 定时任务 (cron) + 计划 (Plan 模式)
- **羊毛进度**：按 Kimi K3 官方 API 价（¥20 / ¥2 / ¥100 每 1M，未缓存输入 / 缓存命中 / 输出）估算本月 CNY 等效价值
- **用量统计遍历主 Agent 与所有子 Agent 的 `wire.jsonl`**（`agents/main/` + `agents/agent-*/`），不漏算子 Agent
- 遵循 `KIMI_CODE_HOME` 环境变量
- 六套配色（默认 / 青花瓷 / 故宫红 / 千里江山 / 敦煌飞天 / 兰亭晨曦）
- 60 秒自动刷新 + 菜单 Refresh Now（Cmd+R）+ Toggle Window（Cmd+U）

## 要求

- macOS 14.0+（部分视觉能力需 macOS 26）
- 已安装 Kimi Code CLI（数据在 `~/.kimi-code/`，可用 `KIMI_CODE_HOME` 覆盖）
- 构建只需 Swift 工具链（Command Line Tools 即可，无需完整 Xcode）

## 构建 & 运行

```bash
git clone https://github.com/yichensunjoe/Monitor.git
cd Moonitor
bash scripts/bundle.sh        # release 构建 + 打包成 Moonitor.app
open Moonitor.app
```

仅构建（调试）：

```bash
cd src && swift build
```

命令行诊断（扫描真实 `~/.kimi-code` 并打印汇总）：

```bash
cd src && swift run moonitorDiag
```

菜单栏点击图标或 Cmd+U 切换主窗口；菜单 Refresh Now 或 Cmd+R 立即刷新。

## 测试

```bash
cd src && swift run moonitorTests
```

无完整 Xcode 环境下用独立可执行 runner（非 XCTest）覆盖 WireParser、UsageAggregator、ValueEstimator。

## 工作原理

读取 Kimi Code CLI 的本机数据（`session_index.jsonl`、`sessions/<workDirKey>/<sessionId>/agents/*/wire.jsonl`、`workspaces.json`、`status/`、`cron/`、`plans/` 等），解析 `usage.record` 等 wire 协议事件聚合成用量统计。完整 schema 见 [`docs/data-schema.md`](docs/data-schema.md)。

> **关于额度**：Kimi 的 `/usage` 命令显示配额（含加油包余额），但配额由服务端实时下发、不落盘本地，因此 Moonitor 以 **token 用量**为中心，不做 5h / 7d 额度环。如需额度需接入 `kimi web` 的 `/api/v1/*` 或账号 API。

## 目录结构

```
Moonitor/
├── README.md
├── LICENSE
├── .gitignore
├── scripts/bundle.sh            # release 构建 + 打包 .app
├── docs/data-schema.md          # Kimi Code 本地数据 schema
├── src/
│   ├── Package.swift
│   ├── Sources/
│   │   ├── moonitorCore/        # 纯逻辑库（可测）
│   │   ├── moonitor/            # SwiftUI App
│   │   └── moonitorDiag/        # CLI 诊断
│   └── Tests/moonitorTests/     # 独立测试 runner
└── assets/
```

## 后续计划

- 接入 `kimi web` `/api/v1/*` 或账号 API 显示实时配额 / 加油包余额（需授权）
- 全局快捷键 Cmd+U（Carbon `RegisterEventHotKey`）
- 菜单栏 Runtime 弹出菜单 + 状态栏多档显示
- macOS 26 液体玻璃质感与粒子进度环

## 致谢

- [codexU](https://github.com/shanggqm/codexU) - 产品灵感与功能参考
- [Kimi Code CLI](https://moonshotai.github.io/kimi-code/) - Moonshot 的命令行编程助手

## License

MIT
