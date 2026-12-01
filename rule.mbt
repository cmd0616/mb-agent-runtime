// 规则解析器：把条件表达式字符串解析为结构化谓词

/// 比较运算符。
#derive(Eq, Debug)
pub enum CompareOp {
  Eq
  Ne
  Gt
  Lt
  Ge
  Le
}

/// 构造 Eq。
pub fn CompareOp::eq() -> CompareOp { Eq }

/// 构造 Ne。
pub fn CompareOp::ne() -> CompareOp { Ne }

/// 构造 Gt。
pub fn CompareOp::gt() -> CompareOp { Gt }

/// 构造 Lt。
pub fn CompareOp::lt() -> CompareOp { Lt }

/// 构造 Ge。
pub fn CompareOp::ge() -> CompareOp { Ge }

/// 构造 Le。
pub fn CompareOp::le() -> CompareOp { Le }

/// 运算符名称。
pub fn CompareOp::text(self : CompareOp) -> String {
  match self {
    Eq => "=="
    Ne => "!="
    Gt => ">"
    Lt => "<"
    Ge => ">="
    Le => "<="
  }
}

/// 谓词：字段 + 比较运算 + 期望值字符串。
#derive(Eq, Debug)
pub struct Predicate {
  field : String
  op : CompareOp
  expected : String
}

/// 创建谓词。
pub fn Predicate::new(field : String, op : CompareOp, expected : String) -> Predicate {
  { field: field, op: op, expected: expected }
}

/// 谓词描述。
pub fn Predicate::describe(self : Predicate) -> String {
  self.field + " " + self.op.text() + " " + self.expected
}

/// 从字符串解析比较运算符。
pub fn parse_op(s : String) -> CompareOp? {
  if s == "==" {
    Some(Eq)
  } else if s == "!=" {
    Some(Ne)
  } else if s == ">=" {
    Some(Ge)
  } else if s == "<=" {
    Some(Le)
  } else if s == ">" {
    Some(Gt)
  } else if s == "<" {
    Some(Lt)
  } else {
    None
  }
}

/// 把期望值字符串转为整数。
fn to_int(s : String) -> Int {
  let chars = s.to_array()
  let mut result = 0
  let mut negative = false
  let mut start = 0
  if chars.length() > 0 && chars[0] == '-' {
    negative = true
    start = 1
  }
  let mut i = start
  while i < chars.length() {
    result = result * 10 + (chars[i].to_int() - 48)
    i += 1
  }
  if negative { -result } else { result }
}

/// 逐字符构建字符串，跳过首尾空白。
fn build_trimmed(chars : Array[Char], start : Int, end : Int) -> String {
  let mut result = ""
  let mut started = false
  let mut last = end
  while last >= start && (chars[last] == ' ' || chars[last] == '\t') {
    last -= 1
  }
  let mut i = start
  while i <= last {
    let c = chars[i]
    if c != ' ' && c != '\t' {
      started = true
      result = result + c.to_string()
    } else if started {
      result = result + " "
    }
    i += 1
  }
  result
}

/// 查找字符串中第一个运算符的位置与长度。
fn find_operator(s : String) -> (Int, Int, CompareOp) {
  let chars = s.to_array()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '=' && i + 1 < chars.length() && chars[i + 1] == '=' {
      return (i, 2, Eq)
    }
    if chars[i] == '!' && i + 1 < chars.length() && chars[i + 1] == '=' {
      return (i, 2, Ne)
    }
    if chars[i] == '>' && i + 1 < chars.length() && chars[i + 1] == '=' {
      return (i, 2, Ge)
    }
    if chars[i] == '<' && i + 1 < chars.length() && chars[i + 1] == '=' {
      return (i, 2, Le)
    }
    if chars[i] == '>' {
      return (i, 1, Gt)
    }
    if chars[i] == '<' {
      return (i, 1, Lt)
    }
    i += 1
  }
  (-1, 0, Eq)
}

/// 解析条件字符串为谓词。
/// 支持 "field > 0"、"evidence.length > 0" 等简单形式。
pub fn parse_predicate(text : String) -> Predicate? {
  let chars = text.to_array()
  let (pos, len, op) = find_operator(text)
  if pos < 0 {
    return None
  }
  let field = build_trimmed(chars, 0, pos - 1)
  let expected = build_trimmed(chars, pos + len, chars.length() - 1)
  if field.length() == 0 || expected.length() == 0 {
    return None
  }
  Some(Predicate::new(field, op, expected))
}

/// 在整数上下文上求值谓词。
pub fn eval_predicate(pred : Predicate, value : Int) -> Bool {
  let expected = to_int(pred.expected)
  match pred.op {
    Eq => value == expected
    Ne => value != expected
    Gt => value > expected
    Lt => value < expected
    Ge => value >= expected
    Le => value <= expected
  }
}

/// 规则集合：按名称索引谓词。
pub struct RuleSet {
  rules : Map[String, Predicate]
}

/// 创建空规则集。
pub fn RuleSet::new() -> RuleSet {
  { rules: Map([]) }
}

/// 添加规则。
pub fn RuleSet::add(self : RuleSet, name : String, pred : Predicate) -> Unit {
  self.rules[name] = pred
}

/// 查找规则。
pub fn RuleSet::get(self : RuleSet, name : String) -> Predicate? {
  self.rules.get(name)
}

/// 规则数量。
pub fn RuleSet::len(self : RuleSet) -> Int {
  self.rules.length()
}

/// 批量求值：按谓词字段名从 values 取值，所有规则都通过才返回 true。
pub fn RuleSet::all_pass(self : RuleSet, values : Map[String, Int]) -> Bool {
  let mut all_ok = true
  for name in self.rules.keys() {
    match self.rules.get(name) {
      Some(p) => {
        match values.get(p.field) {
          Some(v) => {
            if !eval_predicate(p, v) {
              all_ok = false
            }
          }
          None => all_ok = false
        }
      }
      None => all_ok = false
    }
  }
  all_ok
}
