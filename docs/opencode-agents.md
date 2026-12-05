## Agents

https://opencode.ai/docs/agents/

Agents are specialized AI assistants that can be configured for specific tasks and workflows. They allow you to create focused tools with custom prompts, models, and tool access.
智能体是专门的人工智能助手，可针对特定任务和工作流程进行配置。它们允许你创建具有自定义提示词、模型和工具访问权限的专用工具。


**Types**

* primary agents
* subagents


### Markdown

Define agents using markdown files. Place them in:

Global: `~/.config/opencode/agents/`
Per-project: `.opencode/agents/`


### Agent Options

| 字段 | 说明 |
|---|---|
| `model` | 模型 ID |
| `variant` | 模型变体（可选） |
| `temperature` / `top_p` | 采样参数 |
| `prompt` | 系统提示词 |
| `steps` | 最大 agentic 迭代次数（v2；v1 的 `maxSteps` 已 deprecated） |
| `disable` | 禁用该 agent |
| `mode` | `primary` / `subagent` / `all` |
| `permission` | 工具权限（v2；`tools` 已 deprecated） |
| `hidden` | 在 @ 菜单中隐藏 subagent |
| `color` | 颜色（十六进制或主题色） |

> v2 中 `tools` 字段已 deprecated，改用 `permission`；`maxSteps` 也已 deprecated，改用 `steps`。

### Use cases

* Build agent: Full development work with all tools enabled
* Plan agent: Analysis and planning without making changes
* Review agent: Code review with read-only access plus documentation tools
* Debug agent: Focused on investigation with bash and read tools enabled
* Docs agent: Documentation writing with file operations but no system commands
