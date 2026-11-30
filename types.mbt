// 公共类型定义

/// Agent 执行上下文，贯穿整个状态机运行周期。
pub struct Context {
  current_state : String
  input : String
  trace : Array[String]
}

/// 创建执行上下文。
pub fn Context::new(initial : String, input : String) -> Context {
  { current_state: initial, input: input, trace: [] }
}

/// 追加一条轨迹记录。
pub fn Context::log(self : Context, message : String) -> Unit {
  self.trace.push(message)
}

/// 执行结果。
pub struct RunResult {
  output : String
  trace : Array[String]
}

/// 创建执行结果。
pub fn RunResult::new(output : String, trace : Array[String]) -> RunResult {
  { output: output, trace: trace }
}
