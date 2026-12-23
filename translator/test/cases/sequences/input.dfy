// seq<T> becomes ValueSeq<T>.
module Sequences {
  function Nothing(): seq<string> {
    []
  }

  function Two(a: string, b: string): seq<string> {
    [a, b]
  }

  function First(s: seq<string>): string {
    if |s| == 0 then "" else s[0]
  }

  function Rest(s: seq<string>): seq<string> {
    if |s| == 0 then s else s[1..]
  }

  function FirstTwo(s: seq<string>): seq<string> {
    if |s| < 2 then s else s[..2]
  }

  function Inner(s: seq<string>): seq<string> {
    if |s| < 2 then [] else s[1..|s| - 1]
  }

  function Join(a: seq<string>, b: seq<string>): seq<string> {
    a + b
  }

  predicate Has(s: seq<string>, wanted: string) {
    wanted in s
  }

  predicate Lacks(s: seq<string>, wanted: string) {
    wanted !in s
  }

  predicate Same(a: seq<string>, b: seq<string>) {
    a == b
  }

  function Reversed(s: seq<string>): seq<string> {
    if |s| == 0 then [] else Reversed(s[1..]) + [s[0]]
  }

  function Flat(table: seq<seq<string>>): seq<string> {
    if |table| == 0 then [] else table[0] + Flat(table[1..])
  }

  function Grid(a: seq<string>, b: seq<string>): seq<seq<string>> {
    [a, b, a + b]
  }
}
