# OpenCode v1 → v2 迁移记录（2026-12-05）

本文记录一次完整的 OpenCode v1 → v2 迁移：清理 v1 配置残留、恢复 context7 MCP、把 npm 安装切换为 standalone 二进制，以及过程中遇到的坑和最终验证方式。

> 2026-12-07 后续更新：已清理 v1 会话/存储/日志/快照，npm 版 v2 已卸载并切换到 standalone；最终配置增加 `wiki-mcp`，主题改为 `gruvbox`。详见文末 [v1 残留清理记录](#2026-12-07v1-残留清理与最终配置)。

## 环境

| 项目 | 值 |
|---|---|
| 系统 | Debian 12 (bookworm) |
| OpenCode | v2.4.5 |
| 用户 | root |
| 配置目录 | `~/.config/opencode/` |
| 最终安装方式 | standalone 二进制（`~/.opencode/bin/opencode`） |
| 终端 | `TERM=xterm-256color` |
| 主题 | `gruvbox`（dark） |
| MCP | `wiki-mcp`、`context7` |
| 插件 | `oh-my-openagent@5.1.84` |

## 时间线

1. 检查 v2 配置加载：`config.json` 未生效，context7 丢失。
2. 修复 `cli.json` 语法错误（缺逗号、重复 `animations`）。
3. 把 `mcp` 从 `cli.json` 移到 `opencode.json` 的 `mcp.servers`，`plugin` 改为 `plugins`。
4. 把 key 改为 `{env:CONTEXT7_API_KEY}`，收紧 `.bashrc` 权限。
5. 测试网络：opencode.ai 正常，npm registry 慢，npmmirror 快，IPv6 不通。
6. 卸载 npm 版（1.1GB），用官方脚本从本地 tar 包安装 standalone 到 `~/.opencode/bin`。
7. 从独立终端重启 service，验证新二进制、context7 和插件。

## 迁移前的问题

1. 旧的 `~/.config/opencode/config.json` 是 v1 配置，v2 不读取，导致 context7 MCP 丢失。
2. `tui.json` 在存在 `cli.json` 时被忽略，TUI 设置没有生效。
3. `cli.json` 曾经不是合法 JSON：`animations` 后缺少逗号，且重复出现两次。
4. `mcp` 被放进了 `cli.json`，但 CLI 配置不读取 MCP，context7 始终不可用。
5. `opencode.json` 仍使用 v1 的 `plugin` 字段。
6. context7 API key 以明文写在配置文件中。
7. 后台 service 仍运行 npm 安装的旧二进制，卸载后进程持有 deleted inode。
8. npm 安装占用约 1.1GB，其中 4 个 linux 变体只用到 1 个。

## 配置拆分：v2 的两份文件

OpenCode v2 把配置拆成服务端和 CLI/TUI 两份：

| 文件 | 作用 | 典型内容 |
|---|---|---|
| `~/.config/opencode/opencode.json` | 服务端/运行时 | `plugins`、`mcp.servers`、`provider`、`model`、`permission`、`update` |
| `~/.config/opencode/cli.json` | CLI/TUI | `theme`、`session`、`keybinds`、`animations`、`diffs`、TUI `plugins` |

### v1 → v2 字段对照

| v1 | v2 |
|---|---|
| `config.json` | `opencode.json`（服务端） |
| `tui.json` | `cli.json` |
| `plugin` | `plugins` |
| `autoupdate` | `update`（`disable` / `notify` / `auto`） |
| `mcp.context7` | `mcp.servers.context7` |
| `opencode.json` 里的 `theme` / `tui` | `cli.json` 里的 `theme` / `session` |

> v2 仍兼容部分 v1 字段（如 `plugin`、`autoupdate`），但会标记 deprecated。新配置应直接使用 v2 字段。

### 最终 `opencode.json`

```json
{
  "$schema": "https://opencode.ai/config.json",
  "update": "notify",
  "plugins": [
    "oh-my-openagent@5.1.84"
  ],
  "mcp": {
    "servers": {
      "wiki-mcp": {
        "type": "remote",
        "url": "{file:~/.secrets/wiki-mcp-url}"
      },
      "context7": {
        "type": "remote",
        "url": "https://mcp.context7.com/mcp",
        "headers": {
          "CONTEXT7_API_KEY": "{env:CONTEXT7_API_KEY}"
        }
      }
    }
  }
}
```

### 最终 `cli.json`

```json
{
  "$schema": "https://opencode.ai/v2/cli.json",
  "theme": {
    "name": "gruvbox",
    "mode": "dark"
  },
  "session": {
    "sidebar": "hide",
    "scrollbar": false,
    "thinking": "show",
    "grouping": "none",
    "markdown": "rendered",
    "verbosity": "medium"
  },
  "animations": false,
  "diffs": {
    "wrap": "word"
  },
  "keybinds": {
    "session.toggle.thinking": "<leader>z",
    "session.toggle.exploration_grouping": "<leader>v",
    "session.verbosity.cycle": "<leader>k",
    "session.tab.next": "f3",
    "session.tab.previous": "shift+f3"
  },
  "plugins": [
    "oh-my-openagent@5.1.84"
  ]
}
```

### 关于插件

`oh-my-openagent` 同时提供 server 和 TUI 入口：

```json
"exports": {
  ".": "./dist/index.js",
  "./server": "./dist/index.js",
  "./tui": "./dist/tui.js"
}
```

因此 `opencode.json` 和 `cli.json` 都列了同一个插件：前者加载 server 部分，后者加载 TUI 部分。

### 关于 API key

不要明文写 key。二选一：

```json
"CONTEXT7_API_KEY": "{env:CONTEXT7_API_KEY}"
```

或使用文件：

```json
"CONTEXT7_API_KEY": "{file:~/.secrets/context7-key}"
```

如果 key 曾经提交进 git 或写入过 `~/.bashrc`，建议直接轮换。`~/.bashrc` 至少应保持 `600` 权限。

> 本仓库的 `config.global.json` 曾经包含明文 key。本次已改为 `{env:CONTEXT7_API_KEY}`，但 git 历史中仍可能保留旧值，建议轮换该 key。

## 二进制迁移：npm → standalone

### 为什么要换

| 项目 | npm 方式 | standalone 二进制 |
|---|---|---|
| 占用空间 | 约 1.1GB | 约 260MB |
| 实际使用 | 4 个 linux 变体中只用 1 个 | 单个文件 |
| 运行时依赖 | 不需要 Node（二进制自带 Bun） | 不需要 Node |
| 更新 | `npm i -g @opencode/cli@x`，会重新装回 4 份 | `opencode upgrade` 或替换单文件 |
| `opencode2` | npm 自动提供 | 官方脚本自动创建 shim |

npm 包本质上只是二进制的下载器，`@opencode/cli` 的 `optionalDependencies` 会把 `cli-linux-x64`、`baseline`、`musl`、`baseline-musl` 都装上。

### 安装步骤

```bash
# 1. 停掉 service（会中断当前 TUI 会话）
opencode service stop

# 2. 卸载 npm 包
npm uninstall -g @opencode/cli

# 3. 下载官方安装脚本
curl -fsSL https://opencode.ai/v2/install -o /tmp/opencode-install.sh

# 4. 从本地二进制安装（装到 ~/.opencode/bin）
bash /tmp/opencode-install.sh --binary /path/to/opencode

# 5. 刷新 PATH
source ~/.bashrc

# 6. 验证
which -a opencode opencode2
opencode --version

# 7. 启动 service
opencode service start
opencode service status
```

如果从网上下载，官方脚本默认从 `registry.npmjs.org` 拉取 tarball。也可以手动从 npmmirror 下载后使用 `--binary`。

### 升级与更新策略

- `opencode upgrade` 会把新版本装到 `~/.opencode/bin`。
- `opencode.json` 的 `update` 可选 `disable` / `notify` / `auto`。
- 如果手动把二进制放到 `/usr/bin`，建议设置 `"update": "disable"`，升级时手动替换，避免出现两套版本。

### service 重启的坑

Agent 实际运行在后台 service 进程里，而 TUI 只是客户端。因此在会话内执行 `opencode service restart` 会杀掉 agent 自己，表现为对话中断。

正确做法：在另一个 SSH 终端执行重启，或退出 TUI 后在普通 shell 里执行：

```bash
~/.opencode/bin/opencode service restart
```

验证新 service 用的是新二进制：

```bash
ps -eo pid,args | grep '[o]pencode serve'
readlink /proc/$(pgrep -f 'opencode serve --service' | head -1)/exe
```

期望输出类似：

```text
/root/.opencode/bin/opencode
```

如果看到 `(deleted)`，说明还在跑旧进程。

## 网络测试结果

安装和升级都依赖网络，实测结果：

| 目标 | 结果 |
|---|---|
| `https://opencode.ai/v2/install` | 200，约 1.7s |
| `https://opencode.ai/update/api/latest/cli/npm` | 200，约 2.1s |
| `registry.npmjs.org` 元数据 | 200，但 5～12s |
| npm tarball（约 132MB） | 0.19～2.2 MB/s，波动较大 |
| `registry.npmmirror.com` 镜像 | 3.5～11 MB/s，明显更快 |
| GitHub / raw / API | 200，0.4～0.6s |
| IPv6 | 不通（连接超时），IPv4 正常 |

结论：

- 控制面（安装脚本、版本 API）正常。
- npm registry 下载慢且不稳定，必要时用 npmmirror。
- IPv6 是黑洞，curl 会回退到 IPv4，但某些工具可能先卡几秒。
- 本地已有 tar 包时，优先用 `install.sh --binary`，完全跳过下载。

## 验证清单

```bash
opencode --version
opencode debug config
opencode mcp list
opencode plugin list
opencode service status
readlink /proc/$(pgrep -f 'opencode serve --service' | head -1)/exe

# v1 残留检查：应该没有输出
ls ~/.config/opencode/config.json ~/.config/opencode/tui.json 2>/dev/null || true
```

预期：

- `opencode --version` → `v2.4.5`（或当前版本）
- `opencode debug config` → 显示 `plugins` 和 `mcp.servers`，占位符已展开
- `opencode mcp list` → `✓ wiki-mcp connected`、`✓ context7 connected`
- `opencode plugin list` → `oh-my-openagent`
- service 的 exe 指向 `~/.opencode/bin/opencode`
- `cli.json` 的 `theme.name` 为 `gruvbox`

> 注意：不要用 `opencode --standalone mcp list` 验证 MCP。`--standalone` 会启动隔离服务，可能显示 `No MCP servers configured`，但实际运行的 service 是连上的。

## 经验总结

1. v2 先看配置是否被加载：`opencode debug config` 只显示 `opencode.json`，不显示 `config.json`。
2. MCP 属于服务端配置，必须放 `opencode.json` 的 `mcp.servers`，不能放 `cli.json`。
3. `plugin` 已 deprecated，统一写 `plugins`。
4. 敏感信息用 `{env:...}` 或 `{file:...}`，不要提交明文。
5. 换二进制后必须重启 service，否则旧进程会继续持有 deleted inode。
6. 重启 service 会中断当前 agent 会话，需从独立终端操作。
7. npm 安装的 1.1GB 主要是 4 个 linux 变体，standalone 只需 260MB。
8. `~/.npm` 缓存可能仍然很大，可用 `npm cache clean --force` 回收（会清空全部 npm 缓存）。

## 2026-12-07：v1 残留清理与最终配置

### 背景

v2 已经运行，但 v1 时代的会话副本、文件存储、快照、日志、npx 缓存和配置备份仍留在磁盘上。本次做一次彻底清理，并把 npm 版 v2 替换为 standalone。

### 清理范围

| 类别 | 位置 | 结果 |
|---|---|---|
| v1 会话（DB） | `session_v2` 中 version=1.x 的 676 个会话，`session`/`message`/`part`/`todo` 旧表 | 删除 676 个会话、12,261 条消息；保留 8 个 v2 会话 |
| v1 文件存储 | `~/.local/share/opencode/storage/` | 删除（19MB） |
| v1 托管工具 | `~/.local/share/opencode/bin/` | 删除（33MB，v1 的 rg/prettier/yaml-LS） |
| v1 日志 | `~/.local/share/opencode/log/2026-*.log` | 删除（5.9MB）；`opencode.log` 开头的 172 行 v1 日志已裁掉 |
| v1 npm 缓存 | `~/.npm/_npx/e2094862b59aac7b`（`opencode-ai@1.14.48`） | 删除（557MB） |
| v1 配置备份 | `~/.opencode/backup/config.json.v1.20261207.bak` | 删除（含明文密钥） |
| v1 快照 | `~/.local/share/opencode/snapshot/` 中无 v2 会话的项目 | 删除 31 个目录（约 1.49GB），保留 skills、dayflaw |
| 数据库体积 | `opencode.db` | `VACUUM` + `wal_checkpoint(TRUNCATE)`：318MB → 19MB |

> 删除前确认 `session_v2` 中 676 个 v1 会话与旧 `session` 表完全重叠；删除后保留的 8 个会话 version 为 `2.2.0`/`2.4.3`/`2.4.5`。

### 切换到 standalone

npm 版 v2 仍占用约 1.1GB，并且 service 还在从 `/usr/lib/node_modules/@opencode/cli` 启动。切换必须在独立终端或脱离 agent service 的会话中执行：

```bash
NEW="$HOME/.opencode/bin/opencode"

# 1. 停掉 npm 版 service（会中断当前 agent 会话）
"$NEW" service stop

# 2. 卸载 npm 包
npm uninstall -g @opencode/cli

# 3. 用 standalone 启动 service
"$NEW" service start
"$NEW" service status
```

本次实际执行时用了 `setsid` 脱离当前会话，避免 service 停止后脚本被杀；日志在 `~/.opencode/finalize.log`。

最终验证：

```bash
which opencode
# /root/.opencode/bin/opencode

readlink /proc/$(pgrep -f 'opencode serve --service' | head -1)/exe
# /root/.opencode/bin/opencode

du -sh /usr/lib/node_modules/@opencode/cli 2>/dev/null || echo "npm package removed"
# npm package removed
```

### 最终配置

- 主题：`gruvbox` + `dark`，适合 `TERM=xterm-256color`。
- MCP：`wiki-mcp` + `context7`，`opencode mcp list` 均 connected。
- 插件：`oh-my-openagent@5.1.84`，`opencode plugin list` 可见。
- `wiki-mcp` 的带 token URL 不再写进配置或仓库，改为：

```text
~/.secrets/wiki-mcp-url   # chmod 600
```

`opencode.json` 中引用：

```json
"wiki-mcp": {
  "type": "remote",
  "url": "{file:~/.secrets/wiki-mcp-url}"
}
```

### v1 残留复查

```bash
# 以下路径都应不存在
ls ~/.local/share/opencode/storage ~/.local/share/opencode/bin 2>/dev/null
ls ~/.npm/_npx/e2094862b59aac7b 2>/dev/null
ls ~/.opencode/backup/config.json.v1.*.bak 2>/dev/null

# 数据库中不应再有 v1 会话
python3 - <<'EOF'
import sqlite3
c = sqlite3.connect('file:/root/.local/share/opencode/opencode.db?mode=ro', uri=True)
print(c.execute("select count(*) from session_v2 where version like '1.%'").fetchone()[0])
EOF
# 期望输出 0
```

## 相关文档

- [OpenCode 配置指南](./opencode-config.md)
- [Agent 配置](./opencode-agents.md)
- [行为规则与 Skills](./opencode-rules.md)
- [模型提供者](./opencode-providers.md)
- 官方配置文档：https://opencode.ai/docs/config/
- 官方 CLI/TUI 配置 Schema：https://opencode.ai/v2/cli.json
