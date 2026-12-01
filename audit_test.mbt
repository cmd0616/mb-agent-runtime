// 审计日志测试

test "AuditLevel 文本" {
  assert_eq(@mb-agent-runtime.AuditLevel::debug().text(), "DEBUG")
  assert_eq(@mb-agent-runtime.AuditLevel::info().text(), "INFO")
  assert_eq(@mb-agent-runtime.AuditLevel::warn().text(), "WARN")
  assert_eq(@mb-agent-runtime.AuditLevel::fatal().text(), "ERROR")
}

test "AuditLog 追加与序号" {
  let log = @mb-agent-runtime.AuditLog::new()
  assert_eq(log.len(), 0)
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "agent", "start", "begin")
  let _ = log.append(@mb-agent-runtime.AuditLevel::fatal(), "tool", "read", "failed")
  assert_eq(log.len(), 2)
  match log.at(0) {
    Some(e) => {
      assert_eq(e.seq, 0)
      assert_eq(e.level, @mb-agent-runtime.AuditLevel::info())
    }
    None => assert_eq(false, true)
  }
  assert_eq(log.at(5), None)
}

test "AuditLog 按级别过滤" {
  let log = @mb-agent-runtime.AuditLog::new()
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "a", "x", "d1")
  let _ = log.append(@mb-agent-runtime.AuditLevel::warn(), "b", "y", "d2")
  let _ = log.append(@mb-agent-runtime.AuditLevel::fatal(), "c", "z", "d3")
  assert_eq(log.count_level(@mb-agent-runtime.AuditLevel::info()), 1)
  assert_eq(log.count_level(@mb-agent-runtime.AuditLevel::warn()), 1)
  assert_eq(log.by_level(@mb-agent-runtime.AuditLevel::fatal()).length(), 1)
  assert_eq(log.has_error(), true)
  assert_eq(log.errors()[0].actor, "c")
}

test "AuditLog 按参与者过滤" {
  let log = @mb-agent-runtime.AuditLog::new()
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "agent", "a", "d1")
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "tool", "b", "d2")
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "agent", "c", "d3")
  assert_eq(log.by_actor("agent").length(), 2)
  assert_eq(log.by_actor("none").length(), 0)
}

test "AuditEvent 格式化" {
  let event = @mb-agent-runtime.AuditEvent::new(3, @mb-agent-runtime.AuditLevel::warn(), "tool", "call", "timeout")
  assert_eq(event.format(), "[3] WARN tool call: timeout")
}

test "AuditLog 摘要" {
  let log = @mb-agent-runtime.AuditLog::new()
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "a", "x", "d1")
  let _ = log.append(@mb-agent-runtime.AuditLevel::info(), "a", "y", "d2")
  let _ = log.append(@mb-agent-runtime.AuditLevel::fatal(), "a", "z", "d3")
  let (total, infos, errors) = log.summary()
  assert_eq(total, 3)
  assert_eq(infos, 2)
  assert_eq(errors, 1)
}

test "TraceEvent 类型文本化" {
  let trace = @mb-agent-runtime.Trace::new()
  let _ = trace.record(@mb-agent-runtime.EventKind::enter_node(), "s", "start")
  let _ = trace.record(@mb-agent-runtime.EventKind::tool_call(), "s", "call")
  let _ = trace.record(@mb-agent-runtime.EventKind::guard_check(), "s", "check")
  let events = trace.filter_node("s")
  assert_eq(events[0].kind_text(), "enter_node")
  assert_eq(events[1].kind_text(), "tool_call")
  assert_eq(events[2].kind_text(), "guard_check")
}

test "audit_from_trace 投影" {
  let trace = @mb-agent-runtime.Trace::new()
  let _ = trace.record(@mb-agent-runtime.EventKind::enter_node(), "s", "start")
  let _ = trace.record(@mb-agent-runtime.EventKind::exit(), "s", "end")
  let log = @mb-agent-runtime.audit_from_trace(trace)
  assert_eq(log.len(), 2)
  assert_eq(log.has_error(), false)
}
