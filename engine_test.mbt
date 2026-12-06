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

test "端到端 MVP：工具真实调用并改变输出" {
  let engine = @mb-agent-runtime.Engine::new("analyze")
  let _ = engine.node("analyze", 3)
  let _ = engine.node("verify", 3)
  let _ = engine.edge("analyze", "verify", "file:a.txt")
  let _ = engine.tool(@mb-agent-runtime.Tool::new("read_file", ["path"], "read_file"))
  let _ = engine.bind_tool("analyze", "read_file", ["a.txt"])

  let outcome = engine.run(@mb-agent-runtime.RunRequest::new("draft", "analyze"))
  assert_eq(outcome.succeeded, true)
  assert_eq(outcome.output, "file:a.txt")
  assert_eq(outcome.output == "draft", false)
  assert_eq(outcome.final_state, "verify")
}

test "端到端 MVP：守卫在运行时拒绝执行" {
  let engine = @mb-agent-runtime.Engine::new("start")
  let _ = engine.node("start", 3)
  let _ = engine.node("end", 3)
  let _ = engine.edge("start", "end", "go")
  let _ = engine.add_guard(
    @mb-agent-runtime.Guard::new("block-go", "input_eq:go", 100),
  )

  let outcome = engine.run(@mb-agent-runtime.RunRequest::new("go", "start"))
  assert_eq(outcome.succeeded, false)
  assert_eq(outcome.final_state, "start")
  assert_eq(outcome.reason.contains("guard rejected"), true)
}

test "端到端 MVP：失败工具触发有界重试并成功" {
  let engine = @mb-agent-runtime.Engine::new("flaky")
  let _ = engine.node("flaky", 3)
  let _ = engine.node("done", 3)
  let _ = engine.edge("flaky", "done", "recovered:payload")
  let _ = engine.tool(@mb-agent-runtime.Tool::new("flaky_tool", ["value"], "fail_once"))
  let _ = engine.bind_tool("flaky", "flaky_tool", ["payload"])

  let outcome = engine.run(@mb-agent-runtime.RunRequest::new("start", "flaky"))
  assert_eq(outcome.succeeded, true)
  assert_eq(outcome.output, "recovered:payload")
  assert_eq(outcome.final_state, "done")
}

test "端到端 MVP：run_detailed 返回真实工具与重试轨迹" {
  let engine = @mb-agent-runtime.Engine::new("flaky")
  let _ = engine.node("flaky", 3)
  let _ = engine.node("done", 3)
  let _ = engine.edge("flaky", "done", "recovered:x")
  let _ = engine.tool(@mb-agent-runtime.Tool::new("flaky_tool", ["value"], "fail_once"))
  let _ = engine.bind_tool("flaky", "flaky_tool", ["x"])

  let (outcome, trace) = engine.run_detailed(@mb-agent-runtime.RunRequest::new("start", "flaky"))
  assert_eq(outcome.succeeded, true)
  assert_eq(trace.count_kind(@mb-agent-runtime.EventKind::tool_call()), 2)
  assert_eq(trace.contains_detail("temporary failure"), true)
  assert_eq(trace.contains_detail("retry"), true)
  assert_eq(trace.count_kind(@mb-agent-runtime.EventKind::exit()), 1)
}

test "端到端 MVP：守卫检查写入真实轨迹" {
  let engine = @mb-agent-runtime.Engine::new("start")
  let _ = engine.node("start", 3)
  let _ = engine.node("end", 3)
  let _ = engine.edge("start", "end", "go")
  let _ = engine.add_guard(
    @mb-agent-runtime.Guard::with_action(
      "warn-on-input",
      "input_eq:block",
      @mb-agent-runtime.GuardAction::warn(),
      100,
    ),
  )

  let (outcome, trace) = engine.run_detailed(@mb-agent-runtime.RunRequest::new("go", "start"))
  assert_eq(outcome.succeeded, true)
  assert_eq(trace.count_kind(@mb-agent-runtime.EventKind::guard_check()), 1)
  assert_eq(trace.contains_detail("guard violated: warn-on-input"), true)
}
