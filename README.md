# Skills 技能管理仓库

> 基于 [npx skills](https://github.com/vercel-labs/skills) 的 Agent Skills 管理与 OpenCode 配置仓库。

## Skills CLI 命令

| Command                      | Description                |
|------------------------------|----------------------------|
| `npx skills ls`              | 列出项目级技能             |
| `npx skills ls -g`           | 列出全局技能               |
| `npx skills ls -a opencode`  | 列出 OpenCode 关联技能     |
| `npx skills find [query]`    | 搜索技能（交互式或关键字） |
| `npx skills remove [skills]` | 移除已安装技能             |
| `npx skills update [skills]` | 更新技能到最新版本         |
| `npx skills init [name]`     | 创建新的 SKILL.md 模板     |

## 目录结构

```
.
├── .agents/skills/               # 通用 Agent Skills（详见 docs/skills.md）
├── docs/                         # OpenCode 使用文档
│   ├── opencode-agents.md        # Agent 配置说明
│   ├── opencode-config.md        # OpenCode v2 配置指南
│   ├── opencode-providers.md     # 模型提供者配置
│   ├── opencode-rules.md         # 行为规则说明
│   ├── opencode-v2-migration.md  # v1 → v2 迁移记录
│   └── skills.md                 # Skills 完整列表
├── opencode/commands/            # OpenCode 自定义命令
│   └── gitcommit                 # Git 提交命令
├── openclaw/                     # OpenClaw Agent 配置
│   └── .agents/skills/           # OpenClaw 专属技能
├── AGENTS.global.md              # 全局 Agent 角色与规则定义
├── config.global.json            # v2 服务端配置模板（opencode.json）
├── cli.global.json               # v2 CLI/TUI 配置模板（cli.json）
├── config.sh                     # 一键部署配置脚本
├── fmtjson                       # JSON 格式化工具
├── skills-lock.json              # 项目技能版本锁定
└── README.md                     # 本文件
```

> 已安装 Skills 的完整列表参见 [docs/skills.md](./docs/skills.md)。

## 快速开始

### 1. 一键配置

```bash
./config.sh
```

非交互式部署可使用 `./config.sh -y`。

将自动完成：
- 创建符号链接 `~/.config/opencode/skills -> .agents/skills`
- 创建符号链接 `~/.config/opencode/commands -> opencode/commands`
- 复制 `AGENTS.global.md` 到 `~/.config/opencode/AGENTS.md`
- 部署服务端配置 `config.global.json -> ~/.config/opencode/opencode.json`
- 部署 CLI/TUI 配置 `cli.global.json -> ~/.config/opencode/cli.json`
- 检测到 v1 的 `config.json` / `tui.json` 时给出警告

对于其他类型Agent，共享skills方式

| Agent   | Command                                      |
|---------|----------------------------------------------|
| copilot | `ln -s $PWD/.agents/skills ~/.agents/skills` |
| cline   | `ln -s $PWD/.agents/skills ~/.cline/skills`  |

## OpenCode v2 配置说明

v2 将配置拆成两份：

- `opencode.json`：服务端配置，放 `plugins`、`mcp.servers`、`provider` 等
- `cli.json`：CLI/TUI 配置，放 `theme`、`session`、`keybinds` 等

v1 的 `config.json` 和 `tui.json` 不再被读取；`plugin` 字段应改为 `plugins`，`autoupdate` 应改为 `update`。完整迁移过程见 [docs/opencode-v2-migration.md](./docs/opencode-v2-migration.md)。

当前全局配置包含 `wiki-mcp`、`context7` 和 `oh-my-openagent@5.1.84`，主题为 `gruvbox`。

敏感信息不要写进模板：`context7` 用 `{env:CONTEXT7_API_KEY}`，`wiki-mcp` 的带 token URL 放在 `~/.secrets/wiki-mcp-url`（`600`），模板用 `{file:~/.secrets/wiki-mcp-url}`。

## 相关链接

- [OpenCode 官方文档](https://opencode.ai/docs)
- [Skills 生态系统](https://skills.sh/)
- [npx skills 工具](https://github.com/vercel-labs/skills)
- [AGENTS.global.md](./AGENTS.global.md) — Agent 角色详细定义

## 更新日志

- **2026-12-07**：清理 v1 会话/存储/日志/快照与 `opencode-ai@1.14.48` npx 缓存；npm 版 v2 卸载并切换到 standalone；主题改为 `gruvbox`；模板新增 `wiki-mcp`（secret 文件引用），保留 `context7` 与 `oh-my-openagent`；新增 [v1 残留清理记录](./docs/opencode-v2-migration.md#2026-12-07v1-残留清理与最终配置)
- **2026-12-05**：完成 OpenCode v2 迁移；新增 `cli.global.json`；`config.sh` 改为部署 `opencode.json` + `cli.json`；新增 [v1 → v2 迁移记录](./docs/opencode-v2-migration.md)；移除模板中的硬编码 CONTEXT7 key，改用 `{env:CONTEXT7_API_KEY}`（旧 key 建议轮换）
- **2025-04-29**：新增 10 个 Go 专项技能（concurrency、data-structures、error-handling、grpc、safety、samber-lo、stretchr-testify、structs-interfaces、troubleshooting、find-skills）；playwright-mcp 移至 OpenClaw 专属技能
- **2025-04-27**：新增 golang-naming、golang-popular-libraries、playwright-mcp、rust-best-practices、gitcommit 技能；文档移至 docs/；新增 openclaw/、config.sh、skills-lock.json
- **2025-02-07**：简化 README，突出仓库核心目的
- **2025-02-05**：初始版本，包含基础技能和 OpenCode 文档
