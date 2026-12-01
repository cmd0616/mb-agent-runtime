// 规则解析器测试

test "parse_op 识别全部运算符" {
  assert_eq(@mb-agent-runtime.parse_op("=="), Some(@mb-agent-runtime.CompareOp::eq()))
  assert_eq(@mb-agent-runtime.parse_op("!="), Some(@mb-agent-runtime.CompareOp::ne()))
  assert_eq(@mb-agent-runtime.parse_op(">="), Some(@mb-agent-runtime.CompareOp::ge()))
  assert_eq(@mb-agent-runtime.parse_op("<="), Some(@mb-agent-runtime.CompareOp::le()))
  assert_eq(@mb-agent-runtime.parse_op(">"), Some(@mb-agent-runtime.CompareOp::gt()))
  assert_eq(@mb-agent-runtime.parse_op("<"), Some(@mb-agent-runtime.CompareOp::lt()))
  assert_eq(@mb-agent-runtime.parse_op("??"), None)
}

test "CompareOp 文本往返" {
  let ops = [
    @mb-agent-runtime.CompareOp::eq(),
    @mb-agent-runtime.CompareOp::ne(),
    @mb-agent-runtime.CompareOp::gt(),
    @mb-agent-runtime.CompareOp::lt(),
    @mb-agent-runtime.CompareOp::ge(),
    @mb-agent-runtime.CompareOp::le(),
  ]
  let texts = ops.map(fn(op) { @mb-agent-runtime.parse_op(op.text()) })
  assert_eq(texts.length(), 6)
  for item in texts {
    match item {
      Some(_) => ()
      None => assert_eq(false, true)
    }
  }
}

test "parse_predicate 解析字段与期望值" {
  match @mb-agent-runtime.parse_predicate("count > 0") {
    Some(p) => {
      assert_eq(p.field, "count")
      assert_eq(p.expected, "0")
      assert_eq(p.op, @mb-agent-runtime.CompareOp::gt())
    }
    None => assert_eq(false, true)
  }
}

test "parse_predicate 支持字段名中的点号" {
  match @mb-agent-runtime.parse_predicate("evidence.length >= 3") {
    Some(p) => {
      assert_eq(p.field, "evidence.length")
      assert_eq(p.op, @mb-agent-runtime.CompareOp::ge())
    }
    None => assert_eq(false, true)
  }
}

test "parse_predicate 拒绝无运算符输入" {
  assert_eq(@mb-agent-runtime.parse_predicate("count"), None)
  assert_eq(@mb-agent-runtime.parse_predicate("> 0"), None)
}

test "eval_predicate 六种比较" {
  let gt = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::gt(), "3")
  let lt = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::lt(), "3")
  let eq = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::eq(), "3")
  let ne = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::ne(), "3")
  let ge = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::ge(), "3")
  let le = @mb-agent-runtime.Predicate::new("x", @mb-agent-runtime.CompareOp::le(), "3")
  assert_eq(@mb-agent-runtime.eval_predicate(gt, 4), true)
  assert_eq(@mb-agent-runtime.eval_predicate(lt, 2), true)
  assert_eq(@mb-agent-runtime.eval_predicate(eq, 3), true)
  assert_eq(@mb-agent-runtime.eval_predicate(ne, 4), true)
  assert_eq(@mb-agent-runtime.eval_predicate(ge, 3), true)
  assert_eq(@mb-agent-runtime.eval_predicate(le, 3), true)
  assert_eq(@mb-agent-runtime.eval_predicate(gt, 3), false)
}

test "Predicate 描述文本" {
  let pred = @mb-agent-runtime.Predicate::new("score", @mb-agent-runtime.CompareOp::ge(), "90")
  assert_eq(pred.describe(), "score >= 90")
}

test "RuleSet 增删查与批量求值" {
  let set = @mb-agent-runtime.RuleSet::new()
  let pred = @mb-agent-runtime.Predicate::new("score", @mb-agent-runtime.CompareOp::ge(), "60")
  set.add("pass", pred)
  assert_eq(set.len(), 1)
  match set.get("pass") {
    Some(_) => ()
    None => assert_eq(false, true)
  }
  let values : Map[String, Int] = Map([])
  values["score"] = 75
  assert_eq(set.all_pass(values), true)
  let low : Map[String, Int] = Map([])
  low["score"] = 30
  assert_eq(set.all_pass(low), false)
}

test "RuleSet 缺值时批量求值为假" {
  let set = @mb-agent-runtime.RuleSet::new()
  let pred = @mb-agent-runtime.Predicate::new("missing", @mb-agent-runtime.CompareOp::gt(), "0")
  set.add("r", pred)
  let values : Map[String, Int] = Map([])
  assert_eq(set.all_pass(values), false)
}
