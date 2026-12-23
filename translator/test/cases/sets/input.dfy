// set<T> becomes ValueSet<T>.
module Sets {
  function Nothing(): set<string> {
    {}
  }

  function Both(a: string, b: string): set<string> {
    {a, b}
  }

  predicate Has(s: set<string>, wanted: string) {
    wanted in s
  }

  predicate Lacks(s: set<string>, wanted: string) {
    wanted !in s
  }

  function Either(a: set<string>, b: set<string>): set<string> {
    a + b
  }

  function Shared(a: set<string>, b: set<string>): set<string> {
    a * b
  }

  function Without(a: set<string>, b: set<string>): set<string> {
    a - b
  }

  function OnlyOne(a: set<string>, b: set<string>): set<string> {
    a + b - a * b
  }

  predicate Within(a: set<string>, b: set<string>) {
    a <= b
  }

  predicate Same(a: set<string>, b: set<string>) {
    a == b
  }

  predicate IsPair(s: set<string>) {
    |s| == 2
  }

  function Size(s: set<string>): nat {
    |s|
  }

  function Groups(a: set<string>, b: set<string>): set<set<string>> {
    {a, b, a + b}
  }

  function Grow(seen: set<string>, frontier: set<string>): set<string> {
    if frontier <= seen then seen else seen + frontier
  }
}
