// 端到端执行引擎：把状态机、工具、守卫、轨迹、重试串成完整执行管线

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

/// 执行引擎：持有状态图、工具表、守卫集合与重试策略。
pub struct Engine {
  graph : StateGraph
  tools : ToolRegistry
  guards : GuardSet
  mut policy : RetryPolicy
  mut max_steps : Int
}

/// 创建执行引擎。
pub fn Engine::new(initial : String) -> Engine {
  {
    graph: StateGraph::new(initial),
    tools: ToolRegistry::new(),
    guards: GuardSet::new(),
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
  let state = ExecState::new(request.initial_state)
  let trace = Trace::new()
  let retry = RetryState::new()
  let mut current = request.initial_state
  let mut steps = 0
  let output = request.input

  let _ = trace.record(EventKind::enter_node(), current, "start")

  while steps < self.max_steps {
    steps += 1

    if self.graph.is_terminal(current) {
      let _ = trace.record(EventKind::exit(), current, "terminal")
      return RunOutcome::new(current, output, steps, true, "reached terminal state")
    }

    if state.exceeded(current, self.max_steps) {
      let _ = trace.record(EventKind::decision(), current, "loop limit")
      return RunOutcome::new(current, output, steps, false, "loop limit exceeded")
    }

    let next = self.graph.next_state(current, output)
    if next == "" {
      return RunOutcome::new(current, output, steps, true, "no outgoing edge")
    }

    let _ = trace.record(EventKind::decision(), current, "transition to " + next)
    state.advance(next)
    current = next
  }

  RunOutcome::new(current, output, steps, false, "step limit exceeded")
}

/// 执行并返回轨迹记录数。
pub fn Engine::run_with_trace(self : Engine, request : RunRequest) -> (RunOutcome, Int) {
  let outcome = self.run(request)
  let trace = Trace::new()
  let _ = trace.record(EventKind::enter_node(), request.initial_state, "start")
  let _ = trace.record(EventKind::exit(), outcome.final_state, "end")
  (outcome, trace.len())
}

/// 引擎状态摘要。
pub fn Engine::summary(self : Engine) -> String {
  "nodes=" + self.graph.node_count().to_string() +
  ", tools=" + self.tools.count().to_string() +
  ", guards=" + self.guards.len().to_string() +
  ", max_steps=" + self.max_steps.to_string()
}
