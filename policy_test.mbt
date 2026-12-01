// 调度策略测试

test "Priority 文本与权重" {
  assert_eq(@mb-agent-runtime.Priority::low().text(), "low")
  assert_eq(@mb-agent-runtime.Priority::normal().text(), "normal")
  assert_eq(@mb-agent-runtime.Priority::high().text(), "high")
  assert_eq(@mb-agent-runtime.Priority::critical().text(), "critical")
  assert_eq(@mb-agent-runtime.Priority::low().weight(), 1)
  assert_eq(@mb-agent-runtime.Priority::critical().weight(), 4)
}

test "parse_priority 往返" {
  assert_eq(@mb-agent-runtime.parse_priority("high"), Some(@mb-agent-runtime.Priority::high()))
  assert_eq(@mb-agent-runtime.parse_priority("critical"), Some(@mb-agent-runtime.Priority::critical()))
  assert_eq(@mb-agent-runtime.parse_priority("urgent"), None)
}

test "Budget 默认值与描述" {
  let budget = @mb-agent-runtime.Budget::default()
  assert_eq(budget.max_steps, 32)
  assert_eq(budget.max_tool_calls, 16)
  assert_eq(budget.max_retries, 3)
  assert_eq(budget.describe(), "steps<=32, tools<=16, retries<=3")
  assert_eq(budget.remaining_steps(10), 22)
}

test "BudgetUsage 计数与超限判定" {
  let usage = @mb-agent-runtime.BudgetUsage::new()
  let budget = @mb-agent-runtime.Budget::new(2, 2, 2)
  assert_eq(usage.exceeded(budget), false)
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  assert_eq(usage.exceeded(budget), true)
  assert_eq(usage.describe(), "steps=3, tools=0, retries=0")
}

test "BudgetUsage 工具与重试维度超限" {
  let usage = @mb-agent-runtime.BudgetUsage::new()
  let budget = @mb-agent-runtime.Budget::new(10, 1, 1)
  let _ = usage.tool_call()
  let _ = usage.tool_call()
  assert_eq(usage.exceeded(budget), true)
  let other = @mb-agent-runtime.BudgetUsage::new()
  let _ = other.retry()
  let _ = other.retry()
  assert_eq(other.exceeded(budget), true)
}

test "select_candidate 优先级优先" {
  let candidates = [
    @mb-agent-runtime.Candidate::new("low", @mb-agent-runtime.Priority::low(), 0),
    @mb-agent-runtime.Candidate::new("high", @mb-agent-runtime.Priority::high(), 99),
  ]
  match @mb-agent-runtime.select_candidate(candidates) {
    Some(c) => assert_eq(c.state, "high")
    None => assert_eq(false, true)
  }
  assert_eq(@mb-agent-runtime.select_candidate([]), None)
}

test "select_candidate 同优先级比代价" {
  let candidates = [
    @mb-agent-runtime.Candidate::new("costly", @mb-agent-runtime.Priority::normal(), 10),
    @mb-agent-runtime.Candidate::new("cheap", @mb-agent-runtime.Priority::normal(), 2),
  ]
  match @mb-agent-runtime.select_candidate(candidates) {
    Some(c) => assert_eq(c.state, "cheap")
    None => assert_eq(false, true)
  }
}

test "filter_by_priority 过滤低优先级" {
  let candidates = [
    @mb-agent-runtime.Candidate::new("a", @mb-agent-runtime.Priority::low(), 1),
    @mb-agent-runtime.Candidate::new("b", @mb-agent-runtime.Priority::high(), 2),
  ]
  let filtered = @mb-agent-runtime.filter_by_priority(candidates, @mb-agent-runtime.Priority::high())
  assert_eq(filtered.length(), 1)
  assert_eq(filtered[0].state, "b")
}

test "sort_candidates 降序排列" {
  let candidates = [
    @mb-agent-runtime.Candidate::new("a", @mb-agent-runtime.Priority::low(), 1),
    @mb-agent-runtime.Candidate::new("b", @mb-agent-runtime.Priority::critical(), 5),
    @mb-agent-runtime.Candidate::new("c", @mb-agent-runtime.Priority::normal(), 2),
  ]
  let sorted = @mb-agent-runtime.sort_candidates(candidates)
  assert_eq(sorted.length(), 3)
  assert_eq(sorted[0].state, "b")
  assert_eq(sorted[2].state, "a")
}

test "decide 三态决策" {
  let budget = @mb-agent-runtime.Budget::new(10, 10, 10)
  let usage = @mb-agent-runtime.BudgetUsage::new()
  assert_eq(@mb-agent-runtime.decision_text(@mb-agent-runtime.decide(usage, budget)), "continue")
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  assert_eq(@mb-agent-runtime.decision_text(@mb-agent-runtime.decide(usage, budget)), "pause")
  let _ = usage.step()
  let _ = usage.step()
  let _ = usage.step()
  assert_eq(@mb-agent-runtime.decision_text(@mb-agent-runtime.decide(usage, budget)), "abort")
}
