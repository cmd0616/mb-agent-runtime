# mb-agent-runtime

**MoonBit Agent 执行运行时** — 把"大模型调用工具完成任务"从裸循环变成有状态机、有约束、有轨迹、可验证的标准化执行层。

## 为什么需要它

MoonBit 生态已有 MCP 协议层（`mcp`/`moonmcp`）、Agent 框架层（`posoco`）、多 Agent 编排层（`workflow`），但缺少一层负责**执行可靠性保证**的运行时：

- Agent 执行流程靠手写循环，没有状态机的确定性与可终止性
- 约束散落在提示词文本里，无法程序化校验，规则冲突靠人工发现
- 执行过程没有结构化轨迹，失败后无法定位与回放
- 失败重试没有有界策略，容易陷入死循环

本项目填补这一空白。

## 核心模块

| 模块 | 职责 |
|---|---|
| `state` | 状态机引擎：节点 + 条件边 + 有界循环控制 |
| `tool` | 工具注册与调用：统一 Tool 接口、参数校验、错误传播 |
| `guard` | 约束守卫：前置/后置断言、产物契约校验、规则冲突检测 |
| `trace` | 执行轨迹：每步记录输入/输出/决策依据，可回放审计 |
| `retry` | 失败恢复：有界重试、失败上下文提炼、降级策略 |

## 使用示例

```moonbit
// 1. 状态机：注册节点与条件边，用访问次数上限约束循环
let graph = StateGraph::new("analyze")
graph.add_node(StateNode::new("analyze", 3))
graph.add_node(StateNode::new("verify", 3))
graph.add_edge(Edge::new("analyze", "verify", "need_verify"))

let state = ExecState::new("analyze")
state.advance("verify")
state.advance("verify")
// state.exceeded("verify", 1) == true  // 访问 2 次，超过上限 1

// 2. 工具注册：统一接口 + 参数校验 + 显式结果
let registry = ToolRegistry::new()
let tool = Tool::new("read_file", ["path"], "handler.read_file")
registry.register(tool)
// tool.validate(["a.txt"]) == true

// 3. 约束守卫：注册时静态检测规则冲突
let guards = GuardSet::new()
guards.add(Guard::new("no-fabrication", "evidence.length > 0", 100))
guards.add(Guard::with_action("warn-mode", "evidence.length > 0", GuardAction::warn(), 90))
// guards.detect_conflicts().length() == 1

// 4. 执行轨迹：记录、查询事件
let trace = Trace::new()
trace.record(EventKind::enter_node(), "analyze", "start")
// trace.filter_node("analyze").length() == 1

// 5. 有界重试：策略 + 状态 + 上下文提炼
let policy = RetryPolicy::default()
let retry = RetryState::new()
// retry.can_retry(policy) == true
retry.record_failure("timeout")
```

## 设计来源

本项目的设计来源于多智能体系统的工程实践：用状态机与条件路由组织 Analyzer→Verifier 流程、设置有界自动修复循环、以规则与产物契约约束输出、通过双盲机制保证验收客观性。这些经过验证的设计被迁移到 MoonBit 生态。

## 与现有库的关系

- **复用**：工具调用走 MCP 协议（`mcp` / `moonmcp`）
- **互补**：`posoco`（Agent 框架）与 `workflow`（多 Agent 编排）聚焦上层组织，本项目聚焦单 Agent 的执行保证层

## 开发原则

- 纯 MoonBit 实现
- 保留连续提交记录
- README + 可运行示例 + 单元测试
- Apache-2.0 开源许可
- AI 辅助开发，范围与人工设计部分见 `docs/ai-usage.md`

## License

Apache-2.0
