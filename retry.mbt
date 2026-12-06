// 失败恢复：有界重试、失败上下文提炼、降级策略

/// 重试策略配置。
#derive(Eq)
pub struct RetryPolicy {
  max_attempts : Int
  refine_prompt : Bool
  fallback : String
}

/// 创建默认重试策略：最多 3 次，提炼提示，降级到人工审查。
pub fn RetryPolicy::default() -> RetryPolicy {
  { max_attempts: 3, refine_prompt: true, fallback: "human_review" }
}

/// 创建自定义重试策略。
pub fn RetryPolicy::new(max_attempts : Int, fallback : String) -> RetryPolicy {
  { max_attempts: max_attempts, refine_prompt: true, fallback: fallback }
}

/// 重试状态。
pub struct RetryState {
  mut attempts : Int
  mut last_error : String
}

/// 创建重试状态。
pub fn RetryState::new() -> RetryState {
  { attempts: 0, last_error: "" }
}

/// 判断是否允许再次重试。
pub fn RetryState::can_retry(self : RetryState, policy : RetryPolicy) -> Bool {
  self.attempts < policy.max_attempts
}

/// 记录一次失败。
pub fn RetryState::record_failure(self : RetryState, error : String) -> Unit {
  self.attempts += 1
  self.last_error = error
}

/// 当前尝试次数。
pub fn RetryState::count(self : RetryState) -> Int {
  self.attempts
}

/// 降级策略：重试耗尽后的处理建议。
pub fn RetryPolicy::exhausted_action(self : RetryPolicy) -> String {
  self.fallback
}

/// 失败上下文提炼：把错误信息组织成下一轮提示。
pub fn refine_context(error : String, attempt : Int) -> String {
  "Previous attempt \{attempt} failed: \{error}. Adjust and retry."
}

/// 构造一次提炼后的重试输入。
pub fn RetryPolicy::refine(self : RetryPolicy, error : String, attempt : Int) -> String {
  if self.refine_prompt {
    refine_context(error, attempt)
  } else {
    error
  }
}
