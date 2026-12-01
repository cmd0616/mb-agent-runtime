// 执行快照：checkpoint 保存与状态恢复

/// 执行快照：记录某一时刻的状态、步数与访问计数。
pub struct Snapshot {
  state : String
  step : Int
  visits : Map[String, Int]
}

/// 创建快照。
pub fn Snapshot::new(state : String, step : Int) -> Snapshot {
  { state: state, step: step, visits: Map([]) }
}

/// 记录节点访问次数。
pub fn Snapshot::set_visit(self : Snapshot, name : String, count : Int) -> Unit {
  self.visits[name] = count
}

/// 查询节点访问次数。
pub fn Snapshot::visit(self : Snapshot, name : String) -> Int {
  match self.visits.get(name) {
    Some(v) => v
    None => 0
  }
}

/// 从执行状态创建快照。
pub fn Snapshot::from_exec(exec : ExecState) -> Snapshot {
  let snap = Snapshot::new(exec.current, exec.step)
  for name in exec.visits.keys() {
    match exec.visits.get(name) {
      Some(v) => snap.set_visit(name, v)
      None => ()
    }
  }
  snap
}

/// 快照描述。
pub fn Snapshot::describe(self : Snapshot) -> String {
  "state=" + self.state + ", step=" + self.step.to_string() +
  ", visited=" + self.visits.length().to_string()
}

/// 比较两个快照的状态与步数是否一致。
pub fn same_state(a : Snapshot, b : Snapshot) -> Bool {
  a.state == b.state && a.step == b.step
}

/// 检查点仓库：按名称保存多个快照。
pub struct CheckpointStore {
  checkpoints : Map[String, Snapshot]
}

/// 创建空仓库。
pub fn CheckpointStore::new() -> CheckpointStore {
  { checkpoints: Map([]) }
}

/// 保存检查点。
pub fn CheckpointStore::save(self : CheckpointStore, name : String, snapshot : Snapshot) -> Unit {
  self.checkpoints[name] = snapshot
}

/// 读取检查点。
pub fn CheckpointStore::load(self : CheckpointStore, name : String) -> Snapshot? {
  self.checkpoints.get(name)
}

/// 检查点数量。
pub fn CheckpointStore::len(self : CheckpointStore) -> Int {
  self.checkpoints.length()
}

/// 是否存在检查点。
pub fn CheckpointStore::has(self : CheckpointStore, name : String) -> Bool {
  match self.checkpoints.get(name) {
    Some(_) => true
    None => false
  }
}

/// 列出全部检查点名称。
pub fn CheckpointStore::names(self : CheckpointStore) -> Array[String] {
  let result : Array[String] = []
  for name in self.checkpoints.keys() {
    result.push(name)
  }
  result
}

/// 从执行结果生成快照（以最终状态为检查点）。
pub fn snapshot_of_outcome(outcome : RunOutcome) -> Snapshot {
  Snapshot::new(outcome.final_state, outcome.steps)
}
