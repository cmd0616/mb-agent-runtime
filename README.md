# mb-agent-runtime

**MoonBit Agent 执行运行时** —— 把“大模型调用工具完成任务”从裸循环变成有状态机、有工具调用、有约束守卫、有失败重试、有真实轨迹、可验证的标准化执行层。

## 核心能力

`Engine::run()` 是完整执行入口，不是状态推进桩。一次运行会真实完成：

```text
RunRequest
  → 进入状态节点
  → 执行绑定工具（ToolRegistry::invoke）
  → 运行时执行守卫（Guard::evaluate）
  → 失败触发有界重试（RetryPolicy / RetryState）
  → 用工具输出驱动状态转移
  → 生成真实执行轨迹（Trace）
  → RunOutcome
```

工具输出会进入 `RunOutcome.output`，而不是把输入原样返回；轨迹通过 `run_detailed()` 返回真实事件序列。

## 为什么需要它

MoonBit 生态已有 MCP 协议层（`mcp`/`moonmcp`）、Agent 框架层（`posoco`）、多 Agent 编排层（`workflow`），但缺少一层负责**执行可靠性保证**的运行时：

- Agent 执行流程靠手写循环，没有状态机的确定性与可终止性
- 约束散落在提示词文本里，无法程序化校验，规则冲突靠人工发现
- 工具调用结果没有进入输出与路由，无法形成真正执行闭环
- 执行过程没有结构化轨迹，失败后无法定位与回放
- 失败重试没有有界策略，容易陷入死循环

本项目填补这一空白。

## 核心模块

| 模块 | 职责 |
|---|---|
| `state` | 状态机引擎：节点 + 条件边 + 有界循环控制 |
| `tool` | 工具注册与调用：统一 Tool 接口、参数校验、内置 handler、错误传播 |
| `guard` | 约束守卫：运行时判定、前后置断言、规则冲突检测 |
| `trace` | 执行轨迹：每步记录输入/输出/工具调用/守卫检查/重试决策 |
| `retry` | 失败恢复：有界重试、失败上下文提炼、降级策略 |
| `engine` | 端到端执行：把状态机、工具、守卫、重试与轨迹串成完整管线 |

## 端到端示例

```moonbit
let engine = Engine::new("analyze")
let _ = engine.node("analyze", 3)
let _ = engine.node("verify", 3)
let _ = engine.edge("analyze", "verify", "file:a.txt")

let _ = engine.tool(Tool::new("read_file", ["path"], "read_file"))
let _ = engine.bind_tool("analyze", "read_file", ["a.txt"])

let outcome = engine.run(RunRequest::new("draft", "analyze"))
// outcome.output == "file:a.txt"
// outcome.final_state == "verify"
```

### 带守卫与真实轨迹

```moonbit
let (outcome, trace) = engine.run_detailed(RunRequest::new("draft", "analyze"))
// trace.count_kind(EventKind::tool_call()) 可统计真实工具调用
// trace.count_kind(EventKind::guard_check()) 可统计守卫检查
```

### 失败重试

内置 `fail_once` handler 第一次失败、第二次成功：

```moonbit
let engine = Engine::new("flaky")
let _ = engine.node("flaky", 3)
let _ = engine.node("done", 3)
let _ = engine.edge("flaky", "done", "recovered:payload")
let _ = engine.tool(Tool::new("flaky_tool", ["value"], "fail_once"))
let _ = engine.bind_tool("flaky", "flaky_tool", ["payload"])

let outcome = engine.run(RunRequest::new("start", "flaky"))
// outcome.output == "recovered:payload"
```

## 守卫条件语法

- `always` / `true`：总是通过
- `never` / `false`：总是拒绝
- `tool_ok` / `tool_failed`：工具调用结果
- `output_nonempty` / `input_nonempty`
- `output_contains:xxx`
- `input_contains:xxx`
- `output_eq:xxx`
- `input_eq:xxx`
- `state:xxx`

守卫动作：

- `Reject`：终止执行，返回失败
- `Warn`：记录 `GuardCheck` 轨迹，继续执行
- `Retry`：触发有界重试

## 独立模块示例

```moonbit
// 状态机：注册节点与条件边，用访问次数上限约束循环
let graph = StateGraph::new("analyze")
graph.add_node(StateNode::new("analyze", 3))
graph.add_node(StateNode::new("verify", 3))
graph.add_edge(Edge::new("analyze", "verify", "need_verify"))

// 工具注册与参数校验
let registry = ToolRegistry::new()
let tool = Tool::new("read_file", ["path"], "read_file")
registry.register(tool)
// tool.validate(["a.txt"]) == true

// 规则冲突静态检测
let guards = GuardSet::new()
guards.add(Guard::new("no-fabrication", "output_contains:evidence", 100))
guards.add(Guard::with_action("warn-mode", "output_contains:evidence", GuardAction::warn(), 90))
// guards.detect_conflicts().length() == 1
```

## 验证

```powershell
moon check
moon test
```

当前共 60 个测试，包含工具调用、守卫执行、失败重试、输出变化与真实轨迹的端到端验收。

## 设计来源

本项目的设计来源于多智能体系统的工程实践：用状态机与条件路由组织 Analyzer→Verifier 流程、设置有界自动修复循环、以规则与产物契约约束输出、通过双盲机制保证验收客观性。这些经过验证的设计被迁移到 MoonBit 生态。

## 与现有库的关系

- **复用**：工具调用协议层可对接 MCP（`mcp` / `moonmcp`）
- **互补**：`posoco`（Agent 框架）与 `workflow`（多 Agent 编排）聚焦上层组织，本项目聚焦单 Agent 的执行保证层

## 开发原则

- 纯 MoonBit 实现
- 保留连续提交记录
- README + 可运行示例 + 单元测试
- Apache-2.0 开源许可
- AI 辅助开发，范围与人工设计部分见 `docs/ai-usage.md`

## License

本项目采用 Apache License, Version 2.0。完整许可证正文见 [LICENSE](LICENSE)。

版权声明见 [NOTICE](NOTICE)。第三方代码与资源说明见 [THIRD-PARTY.md](THIRD-PARTY.md)。
