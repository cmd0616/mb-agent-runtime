// 工具注册与调用：统一 Tool 接口、参数校验、错误传播

/// 工具定义：名称、参数模式与处理函数标识。
#derive(Eq)
pub struct Tool {
  name : String
  params : Array[String]
  handler : String
}

/// 创建一个工具定义。
pub fn Tool::new(name : String, params : Array[String], handler : String) -> Tool {
  { name: name, params: params, handler: handler }
}

/// 参数校验：检查提供的参数数量是否满足要求。
pub fn Tool::validate(self : Tool, provided : Array[String]) -> Bool {
  provided.length() >= self.params.length()
}

/// 工具注册表。
pub struct ToolRegistry {
  tools : Map[String, Tool]
}

/// 创建空注册表。
pub fn ToolRegistry::new() -> ToolRegistry {
  { tools: {} }
}

/// 注册工具；同名工具会被覆盖。
pub fn ToolRegistry::register(self : ToolRegistry, tool : Tool) -> Unit {
  self.tools[tool.name] = tool
}

/// 查找工具。
/// 工具数量。
pub fn ToolRegistry::count(self : ToolRegistry) -> Int {
  self.tools.length()
}

pub fn ToolRegistry::find(self : ToolRegistry, name : String) -> Tool? {
  self.tools.get(name)
}

/// 工具调用结果。
#derive(Eq)
pub struct ToolResult {
  tool : String
  ok : Bool
  output : String
}

/// 构造成功结果。
pub fn ToolResult::success(tool : String, output : String) -> ToolResult {
  { tool: tool, ok: true, output: output }
}

/// 构造失败结果。
pub fn ToolResult::failure(tool : String, reason : String) -> ToolResult {
  { tool: tool, ok: false, output: reason }
}

/// 调用工具。内置 handler 是可执行实现，不再只是字符串标识。
pub fn Tool::invoke(self : Tool, args : Array[String], attempt : Int) -> ToolResult {
  if !self.validate(args) {
    return ToolResult::failure(self.name, "invalid arguments")
  }
  let joined = join_args(args)
  if self.handler == "echo" || self.handler == "first" {
    ToolResult::success(self.name, joined)
  } else if self.handler == "read_file" || self.handler == "handler.read_file" {
    ToolResult::success(self.name, "file:" + joined)
  } else if self.handler == "fail_once" {
    if attempt <= 1 {
      ToolResult::failure(self.name, "temporary failure")
    } else {
      ToolResult::success(self.name, "recovered:" + joined)
    }
  } else if self.handler == "fail_always" {
    ToolResult::failure(self.name, "permanent failure")
  } else {
    ToolResult::success(self.name, self.handler + ":" + joined)
  }
}

/// 通过注册表按名称调用工具。
pub fn ToolRegistry::invoke(self : ToolRegistry, name : String, args : Array[String], attempt : Int) -> ToolResult {
  match self.find(name) {
    Some(tool) => tool.invoke(args, attempt)
    None => ToolResult::failure(name, "tool not found: " + name)
  }
}

fn join_args(args : Array[String]) -> String {
  let mut out = ""
  for arg in args {
    out = out + arg
  }
  out
}
