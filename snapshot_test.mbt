// 执行快照与检查点测试

test "Snapshot 创建与访问计数" {
  let snap = @mb-agent-runtime.Snapshot::new("verify", 3)
  assert_eq(snap.state, "verify")
  assert_eq(snap.step, 3)
  assert_eq(snap.visit("verify"), 0)
  let _ = snap.set_visit("verify", 2)
  assert_eq(snap.visit("verify"), 2)
  assert_eq(snap.visit("absent"), 0)
}

test "Snapshot 描述文本" {
  let snap = @mb-agent-runtime.Snapshot::new("done", 5)
  let _ = snap.set_visit("done", 1)
  assert_eq(snap.describe(), "state=done, step=5, visited=1")
}

test "Snapshot from_exec 从执行状态创建" {
  let exec = @mb-agent-runtime.ExecState::new("analyze")
  let _ = exec.advance("verify")
  let snap = @mb-agent-runtime.Snapshot::from_exec(exec)
  assert_eq(snap.state, "verify")
  assert_eq(snap.step, 1)
  assert_eq(snap.visit("analyze"), 1)
  assert_eq(snap.visit("verify"), 1)
}

test "same_state 比较状态与步数" {
  let a = @mb-agent-runtime.Snapshot::new("s", 1)
  let b = @mb-agent-runtime.Snapshot::new("s", 1)
  let c = @mb-agent-runtime.Snapshot::new("s", 2)
  let d = @mb-agent-runtime.Snapshot::new("t", 1)
  assert_eq(@mb-agent-runtime.same_state(a, b), true)
  assert_eq(@mb-agent-runtime.same_state(a, c), false)
  assert_eq(@mb-agent-runtime.same_state(a, d), false)
}

test "CheckpointStore 保存与读取" {
  let store = @mb-agent-runtime.CheckpointStore::new()
  assert_eq(store.len(), 0)
  assert_eq(store.has("cp1"), false)
  let snap = @mb-agent-runtime.Snapshot::new("paused", 7)
  store.save("cp1", snap)
  assert_eq(store.len(), 1)
  assert_eq(store.has("cp1"), true)
  match store.load("cp1") {
    Some(loaded) => assert_eq(loaded.state, "paused")
    None => assert_eq(false, true)
  }
  assert_eq(store.has("absent"), false)
}

test "CheckpointStore 名称列表" {
  let store = @mb-agent-runtime.CheckpointStore::new()
  store.save("a", @mb-agent-runtime.Snapshot::new("s1", 1))
  store.save("b", @mb-agent-runtime.Snapshot::new("s2", 2))
  assert_eq(store.len(), 2)
  assert_eq(store.names().length(), 2)
}

test "snapshot_of_outcome 从执行结果生成" {
  let outcome = @mb-agent-runtime.RunOutcome::new("final", "out", 9, true, "ok")
  let snap = @mb-agent-runtime.snapshot_of_outcome(outcome)
  assert_eq(snap.state, "final")
  assert_eq(snap.step, 9)
}
