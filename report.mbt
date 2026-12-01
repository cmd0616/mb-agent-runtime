// 执行报告：汇总运行结果、轨迹统计与属性检查

/// 报告条目。
#derive(Eq)
pub struct ReportEntry {
  key : String
  value : String
}

/// 创建报告条目。
pub fn ReportEntry::new(key : String, value : String) -> ReportEntry {
  { key: key, value: value }
}

/// 执行报告。
pub struct ExecutionReport {
  entries : Array[ReportEntry]
}

/// 创建空报告。
pub fn ExecutionReport::new() -> ExecutionReport {
  { entries: [] }
}

/// 添加条目。
pub fn ExecutionReport::add(self : ExecutionReport, key : String, value : String) -> Unit {
  self.entries.push(ReportEntry::new(key, value))
}

/// 从执行结果生成报告。
pub fn ExecutionReport::from_outcome(outcome : RunOutcome) -> ExecutionReport {
  let report = ExecutionReport::new()
  report.add("final_state", outcome.final_state)
  report.add("output", outcome.output)
  report.add("steps", outcome.steps.to_string())
  report.add("succeeded", outcome.succeeded.to_string())
  report.add("reason", outcome.reason)
  report
}

/// 条目数。
pub fn ExecutionReport::len(self : ExecutionReport) -> Int {
  self.entries.length()
}

/// 查询条目。
pub fn ExecutionReport::get(self : ExecutionReport, key : String) -> String {
  for entry in self.entries {
    if entry.key == key {
      return entry.value
    }
  }
  ""
}

/// 是否包含某键。
pub fn ExecutionReport::has(self : ExecutionReport, key : String) -> Bool {
  self.get(key).length() > 0
}

/// 格式化为多行文本。
pub fn ExecutionReport::format(self : ExecutionReport) -> String {
  let mut out = ""
  for entry in self.entries {
    out = out + entry.key + ": " + entry.value + "\n"
  }
  out
}

/// 汇总统计报告。
pub fn summary_report(outcomes : Array[RunOutcome]) -> ExecutionReport {
  let report = ExecutionReport::new()
  let mut succeeded = 0
  let mut total_steps = 0
  for outcome in outcomes {
    if outcome.succeeded {
      succeeded += 1
    }
    total_steps += outcome.steps
  }
  report.add("total_runs", outcomes.length().to_string())
  report.add("succeeded", succeeded.to_string())
  report.add("failed", (outcomes.length() - succeeded).to_string())
  report.add("total_steps", total_steps.to_string())
  report
}

/// 成功率（0-100）。
pub fn success_rate(report : ExecutionReport) -> Int {
  let total = report.get("total_runs")
  let succeeded = report.get("succeeded")
  if total.length() == 0 || total == "0" {
    return 0
  }
  let t = str_to_int(total)
  let s = str_to_int(succeeded)
  if t == 0 { 0 } else { s * 100 / t }
}

/// 字符串转整数辅助。
fn str_to_int(s : String) -> Int {
  let chars = s.to_array()
  let mut result = 0
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c >= '0' && c <= '9' {
      result = result * 10 + (c.to_int() - 48)
    }
    i += 1
  }
  result
}
