# OpenCode 配置（v2）

## REFERENCE

- https://opencode.ai/docs/config/
- https://opencode.ai/docs/cli/theme/
- https://github.com/awesome-opencode/awesome-opencode

## v2 的两份配置

OpenCode v2 把配置拆成服务端和 CLI/TUI 两份：

| 文件 | 作用 | 典型内容 |
|---|---|---|
| `~/.config/opencode/opencode.json` | 服务端/运行时 | `plugins`、`mcp.servers`、`provider`、`model`、`permission`、`update` |
| `~/.config/opencode/cli.json` | CLI/TUI | `theme`、`session`、`keybinds`、`animations`、`diffs`、TUI `plugins` |

加载顺序大致为：

1. 远程配置（`.well-known/opencode`），组织级默认值
2. 全局配置 `~/.config/opencode/opencode.json` + `cli.json`
3. 项目配置 `opencode.json`

> v1 的 `config.json` 和 `tui.json` 不会被 v2 读取。迁移方法见 [opencode-v2-migration.md](./opencode-v2-migration.md)。

## v1 → v2 对照

| v1 | v2 |
|---|---|
| `config.json` | `opencode.json`（服务端） |
| `tui.json` | `cli.json` |
| `plugin` | `plugins` |
| `autoupdate` | `update`（`disable` / `notify` / `auto`） |
| `mcp.context7` | `mcp.servers.context7` |
| `opencode.json` 里的 `theme` / `tui` | `cli.json` 里的 `theme` / `session` |

## 示例

### `opencode.json`（服务端）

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

### `cli.json`（CLI/TUI）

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

> 模板中的 `oh-my-openagent@5.1.84` 是当前使用的版本；升级插件时同步修改 `opencode.json` 和 `cli.json` 两处。

## 主题

主题属于终端客户端配置，只能放在 `cli.json`：

```json
"theme": {
  "name": "gruvbox",
  "mode": "dark"
}
```

当前终端使用 `TERM=xterm-256color`，因此选择 `gruvbox`：它本身就是围绕 256 色调色板设计的，量化损失小、对比度高，diff 和代码高亮都清楚。

- 浅色终端可用 `github`。
- 想要更高对比度可用 `monokai`。
- `tokyonight`、`catppuccin` 等偏真彩色，在 256 色下细节会打折；终端支持真彩色时可加 `COLORTERM=truecolor`。

## MCP

MCP 是服务端能力，必须放在 `opencode.json`：

```json
{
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

- 远程服务用 `"type": "remote"` + `url`。
- 本地服务用 `"type": "local"` + `command`。
- 敏感值使用 `{env:VAR}` 或 `{file:path}`，不要明文提交。
- `wiki-mcp` 的 URL 是带 token 的地址，放在 `~/.secrets/wiki-mcp-url`（`600`），模板只引用文件。
- 验证用 `opencode mcp list`，不要加 `--standalone`（隔离服务可能显示为空）。

## 目录命名

`.opencode/` 和 `~/.config/opencode/` 下的子目录使用复数：

```text
agents/  commands/  modes/  plugins/  skills/  tools/  themes/
```

## 服务端

`server` 配置在 v2 中已标记 deprecated。需要自定义监听地址时，直接用 `opencode serve` 的参数：

```bash
opencode serve --hostname 0.0.0.0 --port 8180
```

## 验证

```bash
opencode debug config
opencode mcp list
opencode plugin list
```

预期：

- `opencode debug config` 显示 `plugins` 和 `mcp.servers`，且 `{file:...}` / `{env:...}` 已展开。
- `opencode mcp list` 显示 `wiki-mcp` 和 `context7` 均 connected。
- `opencode plugin list` 显示 `oh-my-openagent`。
- 如果只看到 `opencode.json` 而看不到 `config.json`，说明 v1 文件确实没有被加载。
