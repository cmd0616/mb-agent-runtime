// 约束守卫单元测试

test "Guard 创建与优先级" {
  let g = @mb-agent-runtime.Guard::new("no-fabrication", "evidence.length > 0", 100)
  assert_eq(g.id, "no-fabrication")
  assert_eq(g.priority, 100)
  let w = @mb-agent-runtime.Guard::with_action("warn-only", "x < 0", @mb-agent-runtime.GuardAction::warn(), 50)
  assert_eq(w.id, "warn-only")
}

test "GuardSet 按优先级排序" {
  let set = @mb-agent-runtime.GuardSet::new()
  set.add(@mb-agent-runtime.Guard::new("low", "x == 1", 10))
  set.add(@mb-agent-runtime.Guard::new("high", "y == 2", 100))
  assert_eq(set.guards[0].id, "high")
}

test "冲突检测：相同条件不同动作" {
  let set = @mb-agent-runtime.GuardSet::new()
  let a = @mb-agent-runtime.Guard::new("r1", "status == failed", 100)
  let b = @mb-agent-runtime.Guard::with_action("r2", "status == failed", @mb-agent-runtime.GuardAction::retry(), 90)
  set.add(a)
  set.add(b)
  let conflicts = set.detect_conflicts()
  assert_eq(conflicts.length(), 1)
  assert_eq(conflicts[0].first, "r1")
}

test "冲突检测：无冲突" {
  let set = @mb-agent-runtime.GuardSet::new()
  set.add(@mb-agent-runtime.Guard::new("r1", "status == failed", 100))
  set.add(@mb-agent-runtime.Guard::new("r2", "status == ok", 90))
  assert_eq(set.detect_conflicts().length(), 0)
}
