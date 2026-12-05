# OpenCode v1 → v2 迁移记录（2026-12-05）

本文记录一次完整的 OpenCode v1 → v2 迁移：清理 v1 配置残留、恢复 context7 MCP、把 npm 安装切换为 standalone 二进制，以及过程中遇到的坑和最终验证方式。

## 环境

| 项目 | 值 |
|---|---|
| 系统 | Debian 12 (bookworm) |
| OpenCode | v2.4.5 |
| 用户 | root |
| 配置目录 | `~/.config/opencode/` |
| 最终安装方式 | standalone 二进制（`~/.opencode/bin/opencode`） |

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
    "name": "opencode",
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
- `opencode debug config` → 显示 `plugins` 和 `mcp.servers`
- `opencode mcp list` → `✓ context7 connected`
- `opencode plugin list` → `oh-my-openagent`
- service 的 exe 指向 `~/.opencode/bin/opencode`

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

## 相关文档

- [OpenCode 配置指南](./opencode-config.md)
- [Agent 配置](./opencode-agents.md)
- [行为规则与 Skills](./opencode-rules.md)
- [模型提供者](./opencode-providers.md)
- 官方配置文档：https://opencode.ai/docs/config/
- 官方 CLI/TUI 配置 Schema：https://opencode.ai/v2/cli.json
