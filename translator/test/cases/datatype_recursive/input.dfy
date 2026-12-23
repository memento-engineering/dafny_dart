// Recursive datatypes and the recursive functions over them.
module Recursive {
  datatype Stack<T> = Empty | Push(top: T, rest: Stack<T>)

  datatype Tree = Leaf | Node(left: Tree, name: string, right: Tree)

  function Depth<T>(stack: Stack<T>): nat {
    match stack
    case Empty => 0
    case Push(_, rest) => 1 + Depth(rest)
  }

  function Second<T>(stack: Stack<T>, fallback: T): T {
    match stack
    case Push(_, Push(second, _)) => second
    case _ => fallback
  }

  predicate Holds(tree: Tree, wanted: string) {
    match tree
    case Leaf => false
    case Node(left, name, right) => name == wanted || Holds(left, wanted) || Holds(right, wanted)
  }

  function Labels(tree: Tree): seq<string> {
    match tree
    case Leaf => []
    case Node(left, name, right) => Labels(left) + [name] + Labels(right)
  }

  function Mirror(tree: Tree): Tree {
    match tree
    case Leaf => Leaf
    case Node(left, name, right) => Node(Mirror(right), name, Mirror(left))
  }
}
