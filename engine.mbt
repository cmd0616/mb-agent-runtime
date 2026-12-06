// 端到端执行引擎：状态机、工具、守卫、重试与轨迹的完整执行管线

/// 执行请求：输入文本 + 初始状态。
#derive(Eq)
pub struct RunRequest {
  input : String
  initial_state : String
}

/// 创建执行请求。
pub fn RunRequest::new(input : String, initial_state : String) -> RunRequest {
  { input: input, initial_state: initial_state }
}

/// 执行结果：最终状态、输出文本、步数、是否成功。
#derive(Eq)
pub struct RunOutcome {
  final_state : String
  output : String
  steps : Int
  succeeded : Bool
  reason : String
}

/// 创建执行结果。
pub fn RunOutcome::new(final_state : String, output : String, steps : Int, succeeded : Bool, reason : String) -> RunOutcome {
  { final_state: final_state, output: output, steps: steps, succeeded: succeeded, reason: reason }
}

/// 状态节点上的工具调用绑定。
pub struct ToolCall {
  node : String
  tool : String
  args : Array[String]
}

/// 创建工具调用绑定。
pub fn ToolCall::new(node : String, tool : String, args : Array[String]) -> ToolCall {
  { node: node, tool: tool, args: args }
}

/// 执行引擎：持有状态图、工具表、守卫集合、工具绑定与重试策略。
pub struct Engine {
  graph : StateGraph
  tools : ToolRegistry
  guards : GuardSet
  calls : Array[ToolCall]
  mut policy : RetryPolicy
  mut max_steps : Int
}

/// 创建执行引擎。
pub fn Engine::new(initial : String) -> Engine {
  {
    graph: StateGraph::new(initial),
    tools: ToolRegistry::new(),
    guards: GuardSet::new(),
    calls: [],
    policy: RetryPolicy::default(),
    max_steps: 20,
  }
}

/// 设置最大步数。
pub fn Engine::with_max_steps(self : Engine, max_steps : Int) -> Engine {
  self.max_steps = max_steps
  self
}

/// 设置重试策略。
pub fn Engine::with_policy(self : Engine, policy : RetryPolicy) -> Engine {
  self.policy = policy
  self
}

/// 注册状态节点。
pub fn Engine::node(self : Engine, name : String, max_visits : Int) -> Engine {
  self.graph.add_node(StateNode::new(name, max_visits))
  self
}

/// 注册条件边。
pub fn Engine::edge(self : Engine, from : String, to : String, condition : String) -> Engine {
  self.graph.add_edge(Edge::new(from, to, condition))
  self
}

/// 注册工具。
pub fn Engine::tool(self : Engine, tool : Tool) -> Engine {
  self.tools.register(tool)
  self
}

/// 绑定状态节点到工具调用；`$input` 会在运行时替换为当前输出。
pub fn Engine::bind_tool(self : Engine, node : String, tool : String, args : Array[String]) -> Engine {
  self.calls.push(ToolCall::new(node, tool, args))
  self
}

/// 注册守卫。
pub fn Engine::add_guard(self : Engine, rule : Guard) -> Engine {
  self.guards.add(rule)
  self
}

/// 引擎配置有效性检查。
pub fn Engine::validate(self : Engine) -> Bool {
  if self.graph.node_count() == 0 {
    return false
  }
  if self.guards.detect_conflicts().length() > 0 {
    return false
  }
  true
}

/// 执行请求，返回最终结果。
pub fn Engine::run(self : Engine, request : RunRequest) -> RunOutcome {
  let (outcome, _) = self.run_detailed(request)
  outcome
}

/// 执行请求，同时返回真实执行轨迹。
pub fn Engine::run_detailed(self : Engine, request : RunRequest) -> (RunOutcome, Trace) {
  let state = ExecState::new(request.initial_state)
  let trace = Trace::new()
  let mut current = request.initial_state
  let mut steps = 0
  let mut output = request.input

  let _ = trace.record(EventKind::enter_node(), current, "start")

  while steps < self.max_steps {
    steps += 1

    if self.graph.is_terminal(current) {
      let _ = trace.record(EventKind::exit(), current, "terminal")
      return (RunOutcome::new(current, output, steps, true, "reached terminal state"), trace)
    }

    let limit = self.graph.node_limit(current)
    if limit >= 0 && state.exceeded(current, limit) {
      let _ = trace.record(EventKind::decision(), current, "node visit limit")
      return (RunOutcome::new(current, output, steps, false, "node visit limit exceeded"), trace)
    }

    match self.find_call(current) {
      Some(call) => {
        let retry = RetryState::new()
        let mut working_output = output
        let mut attempt_done = false

        while !attempt_done {
          let attempt = retry.count() + 1
          let resolved_args = resolve_args(call.args, working_output)
          let result = self.tools.invoke(call.tool, resolved_args, attempt)
          let detail = "call " + call.tool + "(" + describe_args(resolved_args) + ") -> " + result.output
          let _ = trace.record(EventKind::tool_call(), current, detail)

          let tool_ok = result.ok
          let mut retry_error = ""
          if tool_ok {
            working_output = result.output
          } else {
            retry_error = result.output
          }

          let decisions = self.guards.evaluate_all(request.input, working_output, current, tool_ok)
          let mut reject_reason = ""
          let mut retry_needed = !tool_ok

          for decision in decisions {
            if !decision.passed {
              let _ = trace.record(EventKind::guard_check(), current, decision.detail)
              match decision.action {
                Reject => {
                  if reject_reason.length() == 0 {
                    reject_reason = decision.detail
                  }
                }
                Retry => {
                  retry_needed = true
                  if retry_error.length() == 0 {
                    retry_error = decision.detail
                  }
                }
                Warn => ()
              }
            }
          }

          if reject_reason.length() > 0 {
            let _ = trace.record(EventKind::exit(), current, "guard rejected")
            return (RunOutcome::new(current, working_output, steps, false, "guard rejected: " + reject_reason), trace)
          }

          if retry_needed {
            retry.record_failure(retry_error)
            if retry.can_retry(self.policy) {
              let refined = self.policy.refine(retry_error, retry.count())
              let _ = trace.record(EventKind::decision(), current, "retry " + retry.count().to_string() + ": " + refined)
              working_output = refined
            } else {
              let _ = trace.record(EventKind::exit(), current, "retry exhausted")
              return (RunOutcome::new(current, working_output, steps, false, "retry exhausted: " + self.policy.exhausted_action()), trace)
            }
          } else {
            attempt_done = true
          }
        }

        output = working_output
      }
      None => {
        let decisions = self.guards.evaluate_all(request.input, output, current, true)
        for decision in decisions {
          if !decision.passed {
            let _ = trace.record(EventKind::guard_check(), current, decision.detail)
            match decision.action {
              Reject => {
                let _ = trace.record(EventKind::exit(), current, "guard rejected")
                return (RunOutcome::new(current, output, steps, false, "guard rejected: " + decision.detail), trace)
              }
              Retry => {
                let _ = trace.record(EventKind::decision(), current, "guard retry required")
              }
              Warn => ()
            }
          }
        }
      }
    }

    let next = self.graph.next_state(current, output)
    if next == "" {
      let _ = trace.record(EventKind::exit(), current, "no outgoing edge")
      return (RunOutcome::new(current, output, steps, true, "no outgoing edge"), trace)
    }

    let _ = trace.record(EventKind::decision(), current, "transition to " + next)
    state.advance(next)
    current = next
  }

  let _ = trace.record(EventKind::exit(), current, "step limit")
  (RunOutcome::new(current, output, steps, false, "step limit exceeded"), trace)
}

/// 执行并返回轨迹记录数。
pub fn Engine::run_with_trace(self : Engine, request : RunRequest) -> (RunOutcome, Int) {
  let (outcome, trace) = self.run_detailed(request)
  (outcome, trace.len())
}

/// 查询节点绑定的工具调用。
pub fn Engine::find_call(self : Engine, node : String) -> ToolCall? {
  for call in self.calls {
    if call.node == node {
      return Some(call)
    }
  }
  None
}

/// 引擎状态摘要。
pub fn Engine::summary(self : Engine) -> String {
  "nodes=" + self.graph.node_count().to_string() +
  ", tools=" + self.tools.count().to_string() +
  ", guards=" + self.guards.len().to_string() +
  ", max_steps=" + self.max_steps.to_string()
}

fn resolve_args(args : Array[String], output : String) -> Array[String] {
  let result : Array[String] = []
  for arg in args {
    if arg == "$input" {
      result.push(output)
    } else {
      result.push(arg)
    }
  }
  result
}

fn describe_args(args : Array[String]) -> String {
  let mut out = ""
  let mut i = 0
  while i < args.length() {
    if i > 0 {
      out = out + ", "
    }
    out = out + args[i]
    i += 1
  }
  out
}
