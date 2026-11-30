# mb-agent-runtime 设计文档

## 1. 设计目标

为 MoonBit 生态提供一个可靠的 Agent 执行运行时，解决"大模型调用工具完成任务"过程中的五个问题：执行流程不可控、约束散落无法校验、失败无限重试、执行过程不可追溯、工具调用无统一接口。

## 2. 模块划分

### 2.1 state（状态机引擎）

- `StateNode`：命名动作节点，带最大访问次数
- `Edge`：条件边，from → to + guard 表达式
- `ExecState`：运行时状态，记录当前节点、各节点访问次数、总步数
- `StateGraph`：图结构，支持 add_node / add_edge

设计决策：用"访问次数上限"实现有界循环，防止 Agent 在状态间无限跳转。这是状态机可靠性的关键约束。

### 2.2 tool（工具注册）

- `Tool`：名称 + 参数列表 + handler 标识
- `ToolRegistry`：注册表，register / find
- `ToolResult`：统一调用结果（ok / output）

设计决策：参数校验在此层完成，错误以 ToolResult 显式返回，不静默吞掉。

### 2.3 guard（约束守卫）

- `Guard`：id + 条件 + 动作 + 优先级
- `GuardSet`：守卫集合，按优先级排序
- `Conflict`：冲突检测结果
- `detect_conflicts`：静态冲突检测算法

设计决策：注册时检测"相同条件 + 不同动作"的规则冲突，把运行期隐患提前到注册期发现。规则冲突是真实系统里最难查的 bug 之一。

### 2.4 trace（执行轨迹）

- `TraceEvent`：step / kind / node / detail
- `Trace`：事件序列，record / len / filter_node

设计决策：完整因果链记录，支持按节点过滤，便于失败定位与回放审计。事件按 step 有序存储，上层可按序读取。

### 2.5 retry（失败恢复）

- `RetryPolicy`：最大次数 + 是否提炼提示 + 降级策略
- `RetryState`：当前尝试次数 + 最后错误
- `refine_context`：失败上下文提炼

设计决策：有界重试 + 降级，避免无限循环；失败信息组织成下一轮提示，提升修复成功率。

## 3. 与现有生态的关系

| 库 | 层次 | 本项目关系 |
|---|---|---|
| mcp / moonmcp | 工具调用协议 | 复用 |
| posoco | Agent 框架 | 互补（我们做执行保证层） |
| workflow | 多 Agent 编排 | 互补（我们聚焦单 Agent） |

## 4. 实现状态

五个核心模块（state / tool / guard / trace / retry）均已实现并通过单元测试。
结构定义、算法逻辑、API 语义和文档均已落地。后续方向：更丰富的示例场景与性能基准。
