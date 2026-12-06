// 执行轨迹：每步记录输入/输出/决策依据，可回放审计

/// 轨迹事件类型。
#derive(Eq)
pub enum EventKind {
  EnterNode
  ToolCall
  GuardCheck
  Decision
  Exit
}

/// 构造 EnterNode 事件类型。
pub fn EventKind::enter_node() -> EventKind {
  EnterNode
}

/// 构造 ToolCall 事件类型。
pub fn EventKind::tool_call() -> EventKind {
  ToolCall
}

/// 构造 GuardCheck 事件类型。
pub fn EventKind::guard_check() -> EventKind {
  GuardCheck
}

/// 构造 Decision 事件类型。
pub fn EventKind::decision() -> EventKind {
  Decision
}

/// 构造 Exit 事件类型。
pub fn EventKind::exit() -> EventKind {
  Exit
}

/// 事件类型转文本。
pub fn EventKind::text(self : EventKind) -> String {
  match self {
    EnterNode => "enter_node"
    ToolCall => "tool_call"
    GuardCheck => "guard_check"
    Decision => "decision"
    Exit => "exit"
  }
}

/// 单条轨迹事件。
#derive(Eq)
pub struct TraceEvent {
  step : Int
  kind : EventKind
  node : String
  detail : String
}

/// 事件类型的文本表示。
pub fn TraceEvent::kind_text(self : TraceEvent) -> String {
  self.kind.text()
}

/// 执行轨迹：事件序列，支持回放。
pub struct Trace {
  events : Array[TraceEvent]
}

/// 创建空轨迹。
pub fn Trace::new() -> Trace {
  { events: [] }
}

/// 记录一条事件。
pub fn Trace::record(self : Trace, kind : EventKind, node : String, detail : String) -> Unit {
  let event : TraceEvent = {
    step: self.events.length(),
    kind: kind,
    node: node,
    detail: detail,
  }
  self.events.push(event)
}

/// 回放：返回事件数量，供上层按序读取。
pub fn Trace::len(self : Trace) -> Int {
  self.events.length()
}

/// 按节点过滤事件，便于定位特定阶段。
pub fn Trace::filter_node(self : Trace, node : String) -> Array[TraceEvent] {
  let result : Array[TraceEvent] = []
  for event in self.events {
    if event.node == node {
      result.push(event)
    }
  }
  result
}

/// 按事件类型过滤。
pub fn Trace::filter_kind(self : Trace, kind : EventKind) -> Array[TraceEvent] {
  let result : Array[TraceEvent] = []
  for event in self.events {
    if event.kind == kind {
      result.push(event)
    }
  }
  result
}

/// 查询某类事件数量。
pub fn Trace::count_kind(self : Trace, kind : EventKind) -> Int {
  self.filter_kind(kind).length()
}

/// 查询事件详情是否存在指定文本。
pub fn Trace::contains_detail(self : Trace, text : String) -> Bool {
  for event in self.events {
    if event.detail.contains(text) {
      return true
    }
  }
  false
}

/// 获取所有事件详情，供报告与测试使用。
pub fn Trace::details(self : Trace) -> Array[String] {
  let result : Array[String] = []
  for event in self.events {
    result.push(event.detail)
  }
  result
}

/// 获取事件节点。
pub fn TraceEvent::node_name(self : TraceEvent) -> String {
  self.node
}

/// 获取事件详情。
pub fn TraceEvent::detail_text(self : TraceEvent) -> String {
  self.detail
}
