# Kimi Code CLI 本地数据 Schema

依据官方文档（`https://moonshotai.github.io/kimi-code/llms-full.txt`）+ 实地核对 `~/.kimi-code/` 整理。Moonitor 仅读取以下文件，不上传任何数据；绝不读 `credentials/`、`oauth/`。

## 数据根目录

默认 `~/.kimi-code/`；可用环境变量 `KIMI_CODE_HOME` 覆盖（Moonitor 已遵循）。

```
$KIMI_CODE_HOME  (默认 ~/.kimi-code)
├── config.toml             # 运行配置（providers/models/loop）
├── tui.toml                # 终端 UI 偏好（含自动更新开关）
├── AGENTS.md               # 全局 Kimi 专属指令（可选）
├── mcp.json                # 用户级 MCP 声明（可选）
├── skills/                 # 用户级 Skill
├── plugins/installed.json  # 已装插件
├── session_index.jsonl     # 会话索引
├── credentials/            # OAuth 凭据（0700/0600，Moonitor 不读）
├── sessions/<workDirKey>/<sessionId>/   # 会话数据（见下）
├── bin/{rg,fd}             # 内置工具缓存
├── logs/kimi-code.log      # 全局诊断日志
├── updates/                # 自动更新状态
├── user-history/<md5(workDir)>.jsonl    # 终端输入历史（按工作目录）
└── status/session_<uuid>.json           # 实时运行状态（文档未列，运行时目录）
```

`workDirKey` = `wd_<slug>_<sha256(workDir) 前 12 位>`。

## 会话目录

```
sessions/<workDirKey>/<sessionId>/
├── state.json              # 元数据：title / lastPrompt / createdAt / updatedAt / forkedFrom / workDir
├── upcoming-goals.json     # TUI 专用 /goal next 队列（非对话内容）
├── logs/kimi-code.log      # 会话级诊断日志
└── agents/
    ├── main/
    │   ├── wire.jsonl      # 主 Agent 完整通信记录（会话恢复/重放用）
    │   ├── plans/<id>.md   # Plan 模式产出的计划文件
    │   ├── cron/<8hex>.json# 定时任务（会话级，kimi resume 时重载，单会话上限 50）
    │   └── tasks/<id>.json + tasks/<id>/output.log   # 后台任务
    └── agent-0/, agent-1/, ...   # 子 Agent 实例，各含独立 wire.jsonl / tasks/
```

> **关键**：子 Agent（`agents/agent-*/`）拥有**独立上下文**，其 token 用量与工具调用只记录在各自的 `wire.jsonl`，**不**回流到主 Agent。统计总用量必须遍历 `agents/*/wire.jsonl`，否则会漏算（实测本机漏算约 21M tokens）。Moonitor 已遍历 main + 所有 agent-*。

### wire.jsonl（核心 transcript，协议 1.4）

每行一个 JSON 事件，`type` 区分。Moonitor 关注：

**`usage.record`** - 每轮 token 用量（用量统计主数据源）
```json
{ "type": "usage.record", "model": "kimi-code/k3",
  "usage": { "inputOther": 14509, "inputCacheRead": 11264,
             "inputCacheCreation": 0, "output": 110 },
  "usageScope": "turn", "time": 1784621891888 }
```
- `inputOther`=未缓存输入；`inputCacheRead`=缓存命中；`inputCacheCreation`=缓存写入；`output`=输出
- `time` 为**毫秒** epoch
- 同样 usage 也出现在 `step.end`（带延迟指标），Moonitor 用更干净的 `usage.record`
- 大 base64 媒体会从 wire.jsonl 卸载到外部 blob 文件（Moonitor 不处理媒体，忽略即可）

**`context.append_loop_event`** - `event.type == "tool.call"` 用于工具统计
```json
{ "type": "context.append_loop_event", "time": ...,
  "event": { "type": "tool.call", "name": "Bash", "args": {...}, "description": "..." } }
```
- `event.name`：Bash/Read/Write/Edit/Grep/Glob/TodoList/Agent/FetchURL/Skill/mcp__…
- `name == "Skill"` 时，skill 名在 `args.name`（备选 skill/skillName/path）

**`turn.prompt`** - 每轮用户输入（今日任务看板用）：`input[].text`，`time` 毫秒。

**`llm.request`** - 每次模型调用元数据（provider/model/modelAlias/thinkingEffort/maxTokens）。

### state.json
`{ title, lastPrompt, createdAt(ISO), updatedAt(ISO), workDir, forkedFrom, ... }`

### tasks/<id>.json（后台任务）
`{ taskId, description, status, detached, kind, startedAt(ms), endedAt(ms), timeoutMs, command, pid, exitCode }`；输出在 `tasks/<id>/output.log`。

### cron/<8hex>.json（定时任务）
`{ cron, prompt, recurring, nextFireAt(ISO) }`；文件名（去 .json）= 任务 id。会话级，`kimi resume` 时重载，单会话上限 50；`KIMI_DISABLE_CRON=1` 可禁用。

### plans/<id>.md（Plan 模式）
Markdown 计划文件，文件名 = plan id。

### status/session_<uuid>.json（实时状态，文档未列）
`{ session_id, event(Stop/PostToolUse/StopFailure…), state(空闲/完成/出错…), tool, cwd, updated_at }`；**`updated_at` 为秒**（与 wire.jsonl 毫秒不同！）。

### workspaces.json
`{ version, workspaces: { "wd_<slug>_<sha12>": { root, name, created_at(ISO), last_opened_at(ISO) } }, deleted_workspace_ids: [] }`

## 额度（与 codexU 的核心差异）

`/usage` 斜杠命令显示 token 用量、上下文占用与**配额信息**（含 Extra Usage / 加油包余额，见 docs 1356 行）。但**配额是实时从 Kimi 账号服务拉取，不落盘本地**——本地无任何 quota/fuel/balance 文件（已核实）。因此 Moonitor 无法从本地读出 5h/7d 额度环。可选方案（均非纯本地、需额外授权）：① `kimi web` 本地服务有 `/api/v1/*` 路由（文档未细列），运行时可查询；② 用 `credentials/` 里的 OAuth 凭据直连账号 API（安全敏感，见 REUSE_AND_PITFALL_LOG §6 凭据处理）。当前 Moonitor 以 **token 用量**为中心。

## 定价（羊毛进度用）

Kimi K3 官方 API 价（CNY / 1M tokens）：未缓存输入 **¥20** · 缓存命中 **¥2** · 输出 **¥100**（来源 `https://platform.kimi.com/docs/pricing/chat-k3.md`）。Kimi Code 本身为订阅 / 加油包计费，羊毛进度仅作 API 等效参考。
