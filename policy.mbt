// 调度策略：优先级、执行预算与候选状态选择

/// 调度优先级。
#derive(Eq, Debug)
pub enum Priority {
  Low
  Normal
  High
  Critical
}

/// 优先级转文本。
pub fn Priority::text(self : Priority) -> String {
  match self {
    Low => "low"
    Normal => "normal"
    High => "high"
    Critical => "critical"
  }
}

/// 优先级权重（越大越优先）。
pub fn Priority::weight(self : Priority) -> Int {
  match self {
    Low => 1
    Normal => 2
    High => 3
    Critical => 4
  }
}

/// 构造 Low 优先级。
pub fn Priority::low() -> Priority { Low }

/// 构造 Normal 优先级。
pub fn Priority::normal() -> Priority { Normal }

/// 构造 High 优先级。
pub fn Priority::high() -> Priority { High }

/// 构造 Critical 优先级。
pub fn Priority::critical() -> Priority { Critical }

/// 从文本解析优先级。
pub fn parse_priority(text : String) -> Priority? {
  if text == "low" {
    Some(Low)
  } else if text == "normal" {
    Some(Normal)
  } else if text == "high" {
    Some(High)
  } else if text == "critical" {
    Some(Critical)
  } else {
    None
  }
}

/// 执行预算：限制步数、工具调用与重试次数。
#derive(Eq)
pub struct Budget {
  max_steps : Int
  max_tool_calls : Int
  max_retries : Int
}

/// 默认预算。
pub fn Budget::default() -> Budget {
  { max_steps: 32, max_tool_calls: 16, max_retries: 3 }
}

/// 自定义预算。
pub fn Budget::new(max_steps : Int, max_tool_calls : Int, max_retries : Int) -> Budget {
  { max_steps: max_steps, max_tool_calls: max_tool_calls, max_retries: max_retries }
}

/// 预算描述。
pub fn Budget::describe(self : Budget) -> String {
  "steps<=" + self.max_steps.to_string() + ", tools<=" +
  self.max_tool_calls.to_string() + ", retries<=" + self.max_retries.to_string()
}

/// 剩余步数预算。
pub fn Budget::remaining_steps(self : Budget, used : Int) -> Int {
  self.max_steps - used
}

/// 预算使用记录。
pub struct BudgetUsage {
  mut steps : Int
  mut tool_calls : Int
  mut retries : Int
}

/// 创建空 usage。
pub fn BudgetUsage::new() -> BudgetUsage {
  { steps: 0, tool_calls: 0, retries: 0 }
}

/// 记录一步。
pub fn BudgetUsage::step(self : BudgetUsage) -> Unit {
  self.steps += 1
}

/// 记录一次工具调用。
pub fn BudgetUsage::tool_call(self : BudgetUsage) -> Unit {
  self.tool_calls += 1
}

/// 记录一次重试。
pub fn BudgetUsage::retry(self : BudgetUsage) -> Unit {
  self.retries += 1
}

/// 是否超预算：任一维度越界即视为超限。
pub fn BudgetUsage::exceeded(self : BudgetUsage, budget : Budget) -> Bool {
  self.steps > budget.max_steps ||
  self.tool_calls > budget.max_tool_calls ||
  self.retries > budget.max_retries
}

/// usage 描述。
pub fn BudgetUsage::describe(self : BudgetUsage) -> String {
  "steps=" + self.steps.to_string() + ", tools=" +
  self.tool_calls.to_string() + ", retries=" + self.retries.to_string()
}

/// 候选动作：状态 + 优先级 + 代价。
#derive(Eq, Debug)
pub struct Candidate {
  state : String
  priority : Priority
  cost : Int
}

/// 创建候选。
pub fn Candidate::new(state : String, priority : Priority, cost : Int) -> Candidate {
  { state: state, priority: priority, cost: cost }
}

/// 比较候选优劣：优先级高优先，其次代价低。
fn better(a : Candidate, b : Candidate) -> Bool {
  let aw = a.priority.weight()
  let bw = b.priority.weight()
  if aw != bw {
    aw > bw
  } else {
    a.cost < b.cost
  }
}

/// 从候选中选出最优者。
pub fn select_candidate(candidates : Array[Candidate]) -> Candidate? {
  if candidates.length() == 0 {
    return None
  }
  let mut best = candidates[0]
  let mut i = 1
  while i < candidates.length() {
    if better(candidates[i], best) {
      best = candidates[i]
    }
    i += 1
  }
  Some(best)
}

/// 按优先级过滤候选。
pub fn filter_by_priority(candidates : Array[Candidate], min : Priority) -> Array[Candidate] {
  let result : Array[Candidate] = []
  for c in candidates {
    if c.priority.weight() >= min.weight() {
      result.push(c)
    }
  }
  result
}

/// 按优先级降序、代价升序排序（插入排序，规模小且稳定）。
pub fn sort_candidates(candidates : Array[Candidate]) -> Array[Candidate] {
  let result : Array[Candidate] = []
  for c in candidates {
    let mut pos = result.length()
    while pos > 0 && better(c, result[pos - 1]) {
      pos -= 1
    }
    result.insert(pos, c)
  }
  result
}

/// 调度决策：继续、暂停或终止。
#derive(Eq)
pub enum DecisionKind {
  Continue
  Pause
  Abort
}

/// 根据预算使用情况产出调度决策。
pub fn decide(usage : BudgetUsage, budget : Budget) -> DecisionKind {
  if usage.exceeded(budget) {
    Abort
  } else if budget.remaining_steps(usage.steps) <= 2 {
    Pause
  } else {
    Continue
  }
}

/// 决策转文本。
pub fn decision_text(kind : DecisionKind) -> String {
  match kind {
    Continue => "continue"
    Pause => "pause"
    Abort => "abort"
  }
}
