// 产物契约校验测试

test "Artifact 字段读写" {
  let artifact = @mb-agent-runtime.Artifact::new()
  assert_eq(artifact.len(), 0)
  let _ = artifact.set("evidence", "log line 1")
  assert_eq(artifact.len(), 1)
  assert_eq(artifact.has("evidence"), true)
  assert_eq(artifact.get("evidence"), "log line 1")
  assert_eq(artifact.get("absent"), "")
  assert_eq(artifact.has("absent"), false)
}

test "契约校验：缺失必填字段" {
  let artifact = @mb-agent-runtime.Artifact::new()
  let result = @mb-agent-runtime.validate(artifact, @mb-agent-runtime.evidence_contract())
  assert_eq(result.valid, false)
  assert_eq(result.violations.length(), 2)
}

test "契约校验：合规产物通过" {
  let artifact = @mb-agent-runtime.Artifact::new()
  let _ = artifact.set("evidence", "step log")
  let _ = artifact.set("conclusion", "all passed")
  let result = @mb-agent-runtime.validate(artifact, @mb-agent-runtime.evidence_contract())
  assert_eq(result.valid, true)
  assert_eq(result.violations.length(), 0)
}

test "契约校验：字段过短" {
  let artifact = @mb-agent-runtime.Artifact::new()
  let _ = artifact.set("evidence", "x")
  let _ = artifact.set("conclusion", "ok")
  let result = @mb-agent-runtime.validate(artifact, @mb-agent-runtime.evidence_contract())
  assert_eq(result.valid, false)
}

test "测试型契约：可选字段缺省通过" {
  let artifact = @mb-agent-runtime.Artifact::new()
  let _ = artifact.set("test_name", "smoke")
  let _ = artifact.set("result", "pass")
  let result = @mb-agent-runtime.validate(artifact, @mb-agent-runtime.test_contract())
  assert_eq(result.valid, true)
}

test "ContractRule 构造与结果描述" {
  let required = @mb-agent-runtime.ContractRule::required("id")
  assert_eq(required.min_length, 1)
  assert_eq(required.required, true)
  let optional = @mb-agent-runtime.ContractRule::optional("note")
  assert_eq(optional.min_length, 0)
  assert_eq(optional.required, false)
  let ok = @mb-agent-runtime.ContractResult::new(true, [])
  assert_eq(@mb-agent-runtime.describe_result(ok), "contract valid")
  let bad = @mb-agent-runtime.ContractResult::new(false, ["missing id"])
  assert_eq(@mb-agent-runtime.describe_result(bad), "contract violated: 1 issue(s)")
}
