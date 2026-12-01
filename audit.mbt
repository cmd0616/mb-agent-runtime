// 审计日志：结构化事件记录、过滤与导出

/// 审计级别。
#derive(Eq, Debug)
pub enum AuditLevel {
  DebugLevel
  InfoLevel
  WarnLevel
  FatalLevel
}

/// 级别转文本。
pub fn AuditLevel::text(self : AuditLevel) -> String {
  match self {
    DebugLevel => "DEBUG"
    InfoLevel => "INFO"
    WarnLevel => "WARN"
    FatalLevel => "ERROR"
  }
}

/// 构造 Debug 级别。
pub fn AuditLevel::debug() -> AuditLevel { DebugLevel }

/// 构造 Info 级别。
pub fn AuditLevel::info() -> AuditLevel { InfoLevel }

/// 构造 Warn 级别。
pub fn AuditLevel::warn() -> AuditLevel { WarnLevel }

/// 构造 Fatal 级别。
pub fn AuditLevel::fatal() -> AuditLevel { FatalLevel }

/// 审计事件：序号、级别、参与者、动作、详情。
#derive(Eq, Debug)
pub struct AuditEvent {
  seq : Int
  level : AuditLevel
  actor : String
  action : String
  detail : String
}

/// 创建审计事件。
pub fn AuditEvent::new(
  seq : Int,
  level : AuditLevel,
  actor : String,
  action : String,
  detail : String,
) -> AuditEvent {
  { seq: seq, level: level, actor: actor, action: action, detail: detail }
}

/// 事件格式化为单行文本。
pub fn AuditEvent::format(self : AuditEvent) -> String {
  "[" + self.seq.to_string() + "] " + self.level.text() +
  " " + self.actor + " " + self.action + ": " + self.detail
}

/// 审计日志。
pub struct AuditLog {
  events : Array[AuditEvent]
}

/// 创建空日志。
pub fn AuditLog::new() -> AuditLog {
  { events: [] }
}

/// 追加一条事件，序号自增。
pub fn AuditLog::append(
  self : AuditLog,
  level : AuditLevel,
  actor : String,
  action : String,
  detail : String,
) -> Unit {
  let event = AuditEvent::new(self.events.length(), level, actor, action, detail)
  self.events.push(event)
}

/// 事件数量。
pub fn AuditLog::len(self : AuditLog) -> Int {
  self.events.length()
}

/// 读取指定序号的事件。
pub fn AuditLog::at(self : AuditLog, seq : Int) -> AuditEvent? {
  if seq < 0 || seq >= self.events.length() {
    None
  } else {
    Some(self.events[seq])
  }
}

/// 按级别过滤。
pub fn AuditLog::by_level(self : AuditLog, level : AuditLevel) -> Array[AuditEvent] {
  let result : Array[AuditEvent] = []
  for e in self.events {
    if e.level == level {
      result.push(e)
    }
  }
  result
}

/// 按参与者过滤。
pub fn AuditLog::by_actor(self : AuditLog, actor : String) -> Array[AuditEvent] {
  let result : Array[AuditEvent] = []
  for e in self.events {
    if e.actor == actor {
      result.push(e)
    }
  }
  result
}

/// 某级别事件数量。
pub fn AuditLog::count_level(self : AuditLog, level : AuditLevel) -> Int {
  self.by_level(level).length()
}

/// 错误事件。
pub fn AuditLog::errors(self : AuditLog) -> Array[AuditEvent] {
  self.by_level(FatalLevel)
}

/// 是否存在错误事件。
pub fn AuditLog::has_error(self : AuditLog) -> Bool {
  self.errors().length() > 0
}

/// 导出为多行文本。
pub fn AuditLog::format(self : AuditLog) -> String {
  let mut out = ""
  for e in self.events {
    out = out + e.format() + "\n"
  }
  out
}

/// 日志摘要：返回（总数, Info 数, Fatal 数）。
pub fn AuditLog::summary(self : AuditLog) -> (Int, Int, Int) {
  (self.len(), self.count_level(InfoLevel), self.count_level(FatalLevel))
}

/// 从轨迹投影生成审计日志。
pub fn audit_from_trace(trace : Trace) -> AuditLog {
  let log = AuditLog::new()
  for event in trace.events {
    log.append(InfoLevel, event.node, event.kind_text(), event.detail)
  }
  log
}
