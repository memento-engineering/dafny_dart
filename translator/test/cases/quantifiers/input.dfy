// Quantifiers and set comprehensions whose bound variable is drawn from a collection.
module Quantifiers {
  datatype Edge = Edge(source: string, target: string, live: bool)

  predicate AllAllowed(names: seq<string>, allowed: set<string>) {
    forall name <- names :: name in allowed
  }

  predicate AnyBlank(names: seq<string>) {
    exists name <- names :: name == ""
  }

  predicate Disjoint(a: set<string>, b: set<string>) {
    forall name <- a :: name !in b
  }

  predicate AnyLive(edges: set<Edge>) {
    exists edge <- edges :: edge.live
  }

  predicate AllFilled(index: map<string, string>) {
    forall key <- index :: index[key] != ""
  }

  predicate KeysKnown(index: map<string, string>, known: set<string>) {
    forall key <- index.Keys :: key in known
  }

  predicate Covers(a: seq<string>, b: seq<string>) {
    forall wanted <- b :: exists name <- a :: name == wanted
  }

  function Targets(edges: seq<Edge>): set<string> {
    set edge <- edges :: edge.target
  }

  function LiveTargets(edges: seq<Edge>): set<string> {
    set edge <- edges | edge.live :: edge.target
  }

  function Kept(names: set<string>, banned: set<string>): set<string> {
    set name <- names | name !in banned
  }

  function Reversed(edges: set<Edge>): set<Edge> {
    set edge <- edges :: Edge(edge.target, edge.source, edge.live)
  }
}
