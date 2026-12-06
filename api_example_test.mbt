// 验证 README 示例中的 API 调用真实可用

test "README 示例 API 可编译执行" {
  let graph = @mb-agent-runtime.StateGraph::new("analyze")
  graph.add_node(@mb-agent-runtime.StateNode::new("analyze", 3))
  graph.add_node(@mb-agent-runtime.StateNode::new("verify", 3))
  graph.add_edge(@mb-agent-runtime.Edge::new("analyze", "verify", "need_verify"))
  assert_eq(graph.node_count(), 2)

  let state = @mb-agent-runtime.ExecState::new("analyze")
  state.advance("verify")
  state.advance("verify")
  assert_eq(state.exceeded("verify", 1), true)

  let registry = @mb-agent-runtime.ToolRegistry::new()
  let tool = @mb-agent-runtime.Tool::new("read_file", ["path"], "handler.read_file")
  registry.register(tool)
  assert_eq(tool.validate(["a.txt"]), true)

  let guards = @mb-agent-runtime.GuardSet::new()
  guards.add(@mb-agent-runtime.Guard::new("no-fabrication", "evidence.length > 0", 100))
  guards.add(@mb-agent-runtime.Guard::with_action("warn-mode", "evidence.length > 0", @mb-agent-runtime.GuardAction::warn(), 90))
  assert_eq(guards.detect_conflicts().length(), 1)

  let trace = @mb-agent-runtime.Trace::new()
  trace.record(@mb-agent-runtime.EventKind::enter_node(), "analyze", "start")
  assert_eq(trace.filter_node("analyze").length(), 1)

  let policy = @mb-agent-runtime.RetryPolicy::default()
  let retry = @mb-agent-runtime.RetryState::new()
  assert_eq(retry.can_retry(policy), true)
  retry.record_failure("timeout")
}
