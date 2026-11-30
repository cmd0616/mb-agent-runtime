# AI 测试守卫示例

本示例展示如何用 `mb-agent-runtime` 约束 AI 测试产出：用状态机组织 Analyze → Verify 流程，用守卫规则校验产物，用重试状态限制自动修复轮次。

## 使用的规则

- `no-silent-fail`：解析失败必须显式报错，禁止静默跳过
- `no-fabrication`：结论必须附带证据，无证据则拒绝通过
- `bounded-retry`：自动修复轮次有上限，超出后转人工

## 用真实 API 组装

```moonbit
// 状态图：Analyze → Verify
let graph = StateGraph::new("analyze")
graph.add_node(StateNode::new("analyze", 3))
graph.add_node(StateNode::new("verify", 3))
graph.add_edge(Edge::new("analyze", "verify", "need_verify"))

let state = ExecState::new("analyze")
state.advance("verify")
state.advance("verify")  // 第二次访问触发有界循环保护

// 守卫规则：同条件不同动作 → 注册期即报冲突
let guards = GuardSet::new()
guards.add(Guard::new("no-fabrication", "evidence.length > 0", 100))
guards.add(Guard::with_action("no-silent-fail", "evidence.length > 0", GuardAction::warn(), 90))
let conflicts = guards.detect_conflicts()

// 有界重试
let policy = RetryPolicy::new(3, "human_review")
let retry = RetryState::new()
let can_retry = retry.can_retry(policy)

// 轨迹记录
let trace = Trace::new()
trace.record(EventKind::guard_check(), "verify", "checked")
```

## 说明

规则冲突在注册期通过 `detect_conflicts()` 发现，不必等到运行期。
重试次数由 `RetryPolicy.max_attempts` 约束，耗尽后返回 `fallback` 指定的降级策略。
