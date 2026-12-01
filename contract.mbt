// 产物契约校验：验证 Agent 输出的完整性与合规性

/// 契约规则：字段名 + 最小长度 + 是否必需。
#derive(Eq)
pub struct ContractRule {
  field : String
  min_length : Int
  required : Bool
}

/// 创建契约规则。
pub fn ContractRule::new(field : String, min_length : Int, required : Bool) -> ContractRule {
  { field: field, min_length: min_length, required: required }
}

/// 必填规则。
pub fn ContractRule::required(field : String) -> ContractRule {
  ContractRule::new(field, 1, true)
}

/// 可选规则。
pub fn ContractRule::optional(field : String) -> ContractRule {
  ContractRule::new(field, 0, false)
}

/// 产物字段集合。
pub struct Artifact {
  fields : Map[String, String]
}

/// 创建空产物。
pub fn Artifact::new() -> Artifact {
  { fields: Map([]) }
}

/// 设置字段。
pub fn Artifact::set(self : Artifact, name : String, value : String) -> Unit {
  self.fields[name] = value
}

/// 获取字段。
pub fn Artifact::get(self : Artifact, name : String) -> String {
  match self.fields.get(name) {
    Some(v) => v
    None => ""
  }
}

/// 字段是否存在。
pub fn Artifact::has(self : Artifact, name : String) -> Bool {
  match self.fields.get(name) {
    Some(_) => true
    None => false
  }
}

/// 字段数量。
pub fn Artifact::len(self : Artifact) -> Int {
  self.fields.length()
}

/// 契约校验结果。
#derive(Eq)
pub struct ContractResult {
  valid : Bool
  violations : Array[String]
}

/// 创建校验结果。
pub fn ContractResult::new(valid : Bool, violations : Array[String]) -> ContractResult {
  { valid: valid, violations: violations }
}

/// 校验单个规则。
pub fn check_rule(artifact : Artifact, rule : ContractRule) -> String {
  let value = artifact.get(rule.field)
  if rule.required && !artifact.has(rule.field) {
    return "missing required field: " + rule.field
  }
  if value.length() > 0 && value.length() < rule.min_length {
    return "field too short: " + rule.field
  }
  ""
}

/// 校验整份产物。
pub fn validate(artifact : Artifact, rules : Array[ContractRule]) -> ContractResult {
  let violations : Array[String] = []
  for rule in rules {
    let error = check_rule(artifact, rule)
    if error.length() > 0 {
      violations.push(error)
    }
  }
  ContractResult::new(violations.length() == 0, violations)
}

/// 内置契约：证据型产物（要求 evidence 字段）。
pub fn evidence_contract() -> Array[ContractRule] {
  [ContractRule::required("evidence"), ContractRule::new("conclusion", 5, true)]
}

/// 内置契约：测试型产物。
pub fn test_contract() -> Array[ContractRule] {
  [
    ContractRule::required("test_name"),
    ContractRule::required("result"),
    ContractRule::new("details", 10, false),
  ]
}

/// 校验结果描述。
pub fn describe_result(result : ContractResult) -> String {
  if result.valid {
    "contract valid"
  } else {
    "contract violated: " + result.violations.length().to_string() + " issue(s)"
  }
}
