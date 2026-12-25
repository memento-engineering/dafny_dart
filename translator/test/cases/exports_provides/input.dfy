// A datatype that the default export set only provides shows Dart its name and nothing inside it. One
// that any set it extends reveals is as public as ever, also when another set only provides it.
module Provided {
  export Shown
    provides Light, Stamp
    reveals Kind
  export Named
    provides Light, Kind
    reveals Stamp
  export extends Shown, Named
    provides Graph, Shape, Token, Box,
      Build, Tag, Settle, NodesOf, KindOf, IsFinal, HasTag,
      Round, Boxed, NameOf, IsRound, Describe,
      Start, Next, IsGo, IsStop, Stamped, LightOf,
      Issue, Punch, Wrap, Unwrap

  datatype Kind = Obsoletes | Updates

  datatype Light = Red | Amber | Green

  datatype Stamp = Stamp(light: Light, kind: Kind)

  /** A graph that only this library can build. */
  datatype Graph = Graph(
    /** The names of its nodes. */
    nodes: seq<string>,
    nameonly kind: Kind,
    nameonly final: bool,
    nameonly tags: set<string> := {}
  )

  datatype Shape = Circle(name: string, filled: bool := true) | Square(name: string, nameonly final: string)

  datatype Token = Token

  datatype Box<T> = Box(value: T)

  function Build(names: seq<string>, kind: Kind): Graph { Graph(names, kind := kind, final := false) }
  function Tag(graph: Graph, mark: string): Graph {
    Graph(graph.nodes, kind := graph.kind, final := graph.final, tags := graph.tags + {mark})
  }
  function Settle(graph: Graph): Graph {
    Graph(graph.nodes, kind := graph.kind, final := true, tags := graph.tags)
  }
  function NodesOf(graph: Graph): seq<string> { graph.nodes }
  function KindOf(graph: Graph): Kind { match graph case Graph(_, kind, _, _) => kind }
  predicate IsFinal(graph: Graph) { graph.final }
  predicate HasTag(graph: Graph, mark: string) { mark in graph.tags }

  function Round(name: string, filled: bool): Shape { Circle(name, filled) }
  function Boxed(name: string, mark: string): Shape { Square(name, final := mark) }
  function NameOf(shape: Shape): string { shape.name }
  predicate IsRound(shape: Shape) { shape.Circle? }
  function Describe(shape: Shape): string {
    match shape
    case Circle(name, filled) => if filled then name else "ring " + name
    case Square(name, final) => name + final
  }

  function Start(): Light { Red }
  function Next(light: Light): Light {
    match light
    case Red => Green
    case Amber => Red
    case Green => Amber
  }
  predicate IsGo(light: Light) { light.Green? }
  predicate IsStop(light: Light) { light == Red }
  function Stamped(light: Light, kind: Kind): Stamp { Stamp(light, kind) }
  function LightOf(stamp: Stamp): Light { stamp.light }

  function Issue(): Token { Token }
  function Punch(token: Token): string { match token case Token => "punched" }

  function Wrap<T>(item: T): Box<T> { Box(item) }
  function Unwrap<T>(box: Box<T>): T { box.value }
}
