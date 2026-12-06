// 状态机引擎：节点 + 条件边 + 有界循环控制

/// 状态节点：一个命名动作单元。
#derive(Eq)
pub struct StateNode {
  name : String
  max_visit : Int
}

/// 创建一个新的状态节点。
pub fn StateNode::new(name : String, max_visit : Int) -> StateNode {
  { name: name, max_visit: max_visit }
}

/// 条件边：满足条件时从 from 跳转到 to。
#derive(Eq)
pub struct Edge {
  from : String
  to : String
  condition : String
}

/// 创建一条条件边。
pub fn Edge::new(from : String, to : String, condition : String) -> Edge {
  { from: from, to: to, condition: condition }
}

/// 终止状态哨兵。
pub const END : String = "__END__"

/// 执行状态：记录当前节点、访问次数与步数。
pub struct ExecState {
  mut current : String
  visits : Map[String, Int]
  mut step : Int
}

/// 创建一个新的执行状态。
pub fn ExecState::new(initial : String) -> ExecState {
  let visits : Map[String, Int] = Map([])
  visits[initial] = 1
  { current: initial, visits: visits, step: 0 }
}

/// 判断节点访问次数是否超过上限。
pub fn ExecState::exceeded(self : ExecState, name : String, limit : Int) -> Bool {
  match self.visits.get(name) {
    Some(n) => n > limit
    None => false
  }
}

/// 前进一步：更新当前节点、访问计数与步数。
pub fn ExecState::advance(self : ExecState, next : String) -> Unit {
  self.current = next
  self.step += 1
  let n = match self.visits.get(next) {
    Some(v) => v + 1
    None => 1
  }
  self.visits[next] = n
}

/// 状态图：节点表与边表。
pub struct StateGraph {
  nodes : Map[String, StateNode]
  edges : Array[Edge]
  initial : String
}

/// 创建空状态图。
pub fn StateGraph::new(initial : String) -> StateGraph {
  { nodes: Map([]), edges: [], initial: initial }
}

/// 注册节点。
pub fn StateGraph::add_node(self : StateGraph, node : StateNode) -> Unit {
  self.nodes[node.name] = node
}

/// 注册边。
pub fn StateGraph::add_edge(self : StateGraph, edge : Edge) -> Unit {
  self.edges.push(edge)
}

/// 查询节点数量。
pub fn StateGraph::node_count(self : StateGraph) -> Int {
  self.nodes.length()
}

/// 查询边数量。
pub fn StateGraph::edge_count(self : StateGraph) -> Int {
  self.edges.length()
}

/// 判断是否为终止状态（无出边或为 END）。
pub fn StateGraph::is_terminal(self : StateGraph, state : String) -> Bool {
  if state == END {
    return true
  }
  for edge in self.edges {
    if edge.from == state {
      return false
    }
  }
  true
}

/// 根据条件查找从 state 出发的第一条匹配边，返回目标状态。
pub fn StateGraph::next_state(self : StateGraph, state : String, condition : String) -> String {
  for edge in self.edges {
    if edge.from == state && edge.condition == condition {
      return edge.to
    }
  }
  for edge in self.edges {
    if edge.from == state {
      return edge.to
    }
  }
  ""
}

/// 获取某状态的所有出边目标。
pub fn StateGraph::successors(self : StateGraph, state : String) -> Array[String] {
  let result : Array[String] = []
  for edge in self.edges {
    if edge.from == state {
      result.push(edge.to)
    }
  }
  result
}

/// 获取初始状态。
pub fn StateGraph::start(self : StateGraph) -> String {
  self.initial
}

/// 查询节点的访问上限；未注册节点返回 -1。
pub fn StateGraph::node_limit(self : StateGraph, name : String) -> Int {
  match self.nodes.get(name) {
    Some(node) => node.max_visit
    None => -1
  }
}
