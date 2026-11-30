// 状态机引擎单元测试

test "ExecState 初始状态" {
  let s = @mb-agent-runtime.ExecState::new("analyze")
  inspect(s.current, content="analyze")
  inspect(s.step, content="0")
  inspect(s.exceeded("analyze", 5), content="false")
}

test "ExecState 推进与计数" {
  let s = @mb-agent-runtime.ExecState::new("analyze")
  s.advance("verify")
  inspect(s.current, content="verify")
  inspect(s.step, content="1")
  s.advance("verify")
  inspect(s.exceeded("verify", 1), content="true")
}

test "StateGraph 节点与边注册" {
  let g = @mb-agent-runtime.StateGraph::new("analyze")
  g.add_node(@mb-agent-runtime.StateNode::new("analyze", 3))
  g.add_node(@mb-agent-runtime.StateNode::new("verify", 3))
  g.add_edge(@mb-agent-runtime.Edge::new("analyze", "verify", "need_verify"))
  inspect(g.node_count(), content="2")
}
