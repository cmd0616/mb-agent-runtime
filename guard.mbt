// 约束守卫：前置/后置断言、产物契约校验、规则冲突检测

/// 守卫动作：违规时如何处理。
#derive(Eq)
pub enum GuardAction {
  Reject
  Warn
  Retry
}

/// 构造 Warn 动作。
pub fn GuardAction::warn() -> GuardAction {
  Warn
}

/// 构造 Retry 动作。
pub fn GuardAction::retry() -> GuardAction {
  Retry
}

/// 守卫规则：id + 条件表达式 + 违规动作 + 优先级。
pub struct Guard {
  id : String
  condition : String
  action : GuardAction
  priority : Int
}

/// 创建守卫，默认动作为 Reject。
pub fn Guard::new(id : String, condition : String, priority : Int) -> Guard {
  { id: id, condition: condition, action: Reject, priority: priority }
}

/// 创建守卫并指定违规动作。
pub fn Guard::with_action(id : String, condition : String, action : GuardAction, priority : Int) -> Guard {
  { id: id, condition: condition, action: action, priority: priority }
}

/// 冲突检测结果。
#derive(Eq)
pub struct Conflict {
  first : String
  second : String
  reason : String
}

/// 守卫集合。
pub struct GuardSet {
  guards : Array[Guard]
}

/// 创建空集合。
pub fn GuardSet::new() -> GuardSet {
  { guards: [] }
}

/// 添加守卫，按优先级从高到低插入。
pub fn GuardSet::add(self : GuardSet, item : Guard) -> Unit {
  let mut pos = 0
  while pos < self.guards.length() && self.guards[pos].priority >= item.priority {
    pos += 1
  }
  self.guards.insert(pos, item)
}

/// 冲突检测：相同条件但不同动作的规则视为冲突。
/// 这是本项目的核心亮点算法，把运行期隐患提前到注册期发现。
pub fn GuardSet::detect_conflicts(self : GuardSet) -> Array[Conflict] {
  let result : Array[Conflict] = []
  let n = self.guards.length()
  for i in 0..<n {
    for j in (i + 1)..<n {
      let a = self.guards[i]
      let b = self.guards[j]
      if a.condition == b.condition && a.action != b.action {
        result.push({
          first: a.id,
          second: b.id,
          reason: "same condition, different action",
        })
      }
    }
  }
  result
}

/// 守卫数量。
pub fn GuardSet::len(self : GuardSet) -> Int {
  self.guards.length()
}
