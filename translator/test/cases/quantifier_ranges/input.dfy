// The other ways to write a range that is drawn from a collection.
module Ranges {
  datatype Edge = Edge(source: string, target: string, live: bool)

  predicate AllKnown(names: seq<string>, known: set<string>) {
    forall name | name in names :: name in known
  }

  predicate SomeLoop(edges: seq<Edge>) {
    exists edge | edge in edges :: edge.source == edge.target
  }

  predicate NoneLive(edges: seq<Edge>) {
    !exists edge <- edges :: edge.live
  }

  function LiveFrom(edges: set<Edge>, start: string): set<string> {
    set edge <- edges | edge.live && edge.source == start :: edge.target
  }

  function LooseTargets(edges: seq<Edge>, start: string): set<string> {
    set edge <- edges | edge.live || edge.source == start :: edge.target
  }

  function Filled(index: map<string, string>): set<string> {
    set key <- index | index[key] != ""
  }

  function Values(index: map<string, string>): set<string> {
    set key <- index :: index[key]
  }

  function Rest(names: seq<string>): set<string> {
    if |names| == 0 then {} else set name <- names[1..] | name != names[0]
  }
}
