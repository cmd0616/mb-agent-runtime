// 验证 README 示例中的 API 调用真实可用

test "README 示例 API 可编译执行" {
  let graph = StateGraph::new("analyze")
  graph.add_node(StateNode::new("analyze", 3))
  graph.add_node(StateNode::new("verify", 3))
  graph.add_edge(Edge::new("analyze", "verify", "need_verify"))
  assert_eq(graph.node_count(), 2)

  let state = ExecState::new("analyze")
  state.advance("verify")
  state.advance("verify")
  assert_eq(state.exceeded("verify", 1), true)

  let registry = ToolRegistry::new()
  let tool = Tool::new("read_file", ["path"], "handler.read_file")
  registry.register(tool)
  assert_eq(tool.validate(["a.txt"]), true)

  let guards = GuardSet::new()
  guards.add(Guard::new("no-fabrication", "evidence.length > 0", 100))
  guards.add(Guard::with_action("warn-mode", "evidence.length > 0", GuardAction::warn(), 90))
  assert_eq(guards.detect_conflicts().length(), 1)

  let trace = Trace::new()
  trace.record(EventKind::enter_node(), "analyze", "start")
  assert_eq(trace.filter_node("analyze").length(), 1)

  let policy = RetryPolicy::default()
  let retry = RetryState::new()
  assert_eq(retry.can_retry(policy), true)
  retry.record_failure("timeout")
}
