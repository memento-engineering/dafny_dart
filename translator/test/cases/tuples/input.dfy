// Tuples become Dart records.
module Tuples {
  function Swap(pair: (string, bool)): (bool, string) {
    (pair.1, pair.0)
  }

  function Third(triple: (string, bool, string)): string {
    triple.2
  }

  function Split(names: seq<string>): (seq<string>, seq<string>) {
    if |names| == 0 then ([], []) else ([names[0]], names[1..])
  }

  function Head(names: seq<string>): string {
    var (first, _) := Split(names);
    if |first| == 0 then "" else first[0]
  }

  predicate Same(a: (string, bool), b: (string, bool)) {
    a == b
  }

  function Lookup(pairs: seq<(string, string)>, key: string): string {
    if |pairs| == 0 then ""
    else if pairs[0].0 == key then pairs[0].1
    else Lookup(pairs[1..], key)
  }

  function Classify(pair: (bool, bool)): string {
    match pair
    case (true, true) => "both"
    case (true, false) => "first"
    case (false, true) => "second"
    case (false, false) => "neither"
  }

  function Firsts(pairs: set<(string, string)>): set<string> {
    set pair <- pairs :: pair.0
  }
}
