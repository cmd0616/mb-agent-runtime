// 端到端执行引擎测试

test "Engine 配置校验与摘要" {
  let engine = @mb-agent-runtime.Engine::new("analyze")
  let _ = engine.node("analyze", 3)
  let _ = engine.node("verify", 3)
  let _ = engine.edge("analyze", "verify", "need_verify")
  assert_eq(engine.validate(), true)
  assert_eq(engine.summary(), "nodes=2, tools=0, guards=0, max_steps=20")
}

test "Engine 守卫冲突导致配置无效" {
  let engine = @mb-agent-runtime.Engine::new("s")
  let _ = engine.node("s", 3)
  let _ = engine.add_guard(@mb-agent-runtime.Guard::new("r1", "x == 1", 100))
  let _ = engine.add_guard(
    @mb-agent-runtime.Guard::with_action(
      "r2",
      "x == 1",
      @mb-agent-runtime.GuardAction::warn(),
      90,
    ),
  )
  assert_eq(engine.validate(), false)
}

test "Engine run 到达终止状态" {
  let engine = @mb-agent-runtime.Engine::new("start")
  let _ = engine.node("start", 3)
  let _ = engine.node("end", 3)
  let _ = engine.edge("start", "end", "go")
  let req = @mb-agent-runtime.RunRequest::new("go", "start")
  let outcome = engine.run(req)
  assert_eq(outcome.succeeded, true)
  assert_eq(outcome.final_state, "end")
  assert_eq(outcome.steps, 2)
  assert_eq(outcome.reason, "reached terminal state")
}

test "Engine run 无出边视为成功" {
  let engine = @mb-agent-runtime.Engine::new("only")
  let _ = engine.node("only", 3)
  let req = @mb-agent-runtime.RunRequest::new("x", "only")
  let outcome = engine.run(req)
  assert_eq(outcome.succeeded, true)
  assert_eq(outcome.final_state, "only")
  assert_eq(outcome.reason, "reached terminal state")
}

test "Engine run 步数耗尽" {
  let engine = @mb-agent-runtime.Engine::new("loop")
  let _ = engine.node("loop", 100)
  let _ = engine.with_max_steps(3)
  let _ = engine.edge("loop", "loop", "go")
  let req = @mb-agent-runtime.RunRequest::new("go", "loop")
  let outcome = engine.run(req)
  assert_eq(outcome.succeeded, false)
  assert_eq(outcome.reason, "step limit exceeded")
  assert_eq(outcome.steps, 3)
}

test "Engine run_with_trace 返回双事件轨迹" {
  let engine = @mb-agent-runtime.Engine::new("s")
  let _ = engine.node("s", 3)
  let req = @mb-agent-runtime.RunRequest::new("x", "s")
  let (outcome, trace_len) = engine.run_with_trace(req)
  assert_eq(outcome.final_state, "s")
  assert_eq(trace_len, 2)
}

test "RunOutcome 构造函数" {
  let outcome = @mb-agent-runtime.RunOutcome::new("done", "out", 5, true, "ok")
  assert_eq(outcome.final_state, "done")
  assert_eq(outcome.steps, 5)
  assert_eq(outcome.succeeded, true)
}
