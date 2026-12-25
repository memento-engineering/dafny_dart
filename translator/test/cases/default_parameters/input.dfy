// A parameter with a default value becomes an optional parameter in Dart: positional, or named when
// it is nameonly. The default is a Dart constant, and an empty collection is one too. Generated calls
// pass every argument.
module Defaults {
  newtype Rate = r: int | -100 <= r <= 100

  datatype Kind = Obsoletes | Updates

  datatype Option<T> = None | Some(value: T)

  datatype Mode = Mode(strict: bool, kind: Kind)

  datatype Edge = Edge(source: string, target: string, kind: Kind := Updates, live: bool := true)

  datatype Note = Note(text: string, nameonly kind: Kind := Obsoletes, nameonly pinned: bool)

  function Describe(edge: Edge, separator: string := " -> "): string {
    edge.source + separator + edge.target
  }

  function Limit(rate: Rate, low: Rate := -50, high: Rate := 50): Rate {
    if rate < low then low else if rate > high then high else rate
  }

  predicate Admits(kind: Kind, wanted: Option<Kind> := None, mode: Mode := Mode(true, Updates)) {
    match wanted
    case None => !mode.strict || kind == mode.kind
    case Some(only) => only == kind
  }

  predicate Wants(kind: Kind, nameonly wanted: Option<Kind> := Some(Updates), nameonly strict: bool := false) {
    Admits(kind, wanted, Mode(strict, kind))
  }

  function Remark(text: string, nameonly kind: Kind := Updates, nameonly pinned: bool := false): Note {
    Note(text, kind := kind, pinned := pinned)
  }

  // Calls that leave arguments to their defaults.
  function Plain(edge: Edge): string {
    Describe(edge)
  }

  function Dashed(edge: Edge): string {
    Describe(edge, "--")
  }

  function Link(source: string, target: string): Edge {
    Edge(source, target)
  }

  function Dead(source: string, target: string): Edge {
    Edge(source, target, live := false)
  }

  function Limited(rate: Rate): Rate {
    Limit(rate)
  }

  predicate AdmitsAny(kind: Kind) {
    Admits(kind)
  }

  predicate WantsStrictly(kind: Kind) {
    Wants(kind, strict := true)
  }

  function Aside(text: string): Note {
    Remark(text)
  }

  function Flagged(text: string): Note {
    Note(text, pinned := true)
  }

  // Empty collections. Each function builds on its default, with the default on the left.
  type Words = seq<string>

  datatype Box<T> = Box(items: seq<T>)

  datatype Sheet = Sheet(
    name: string,
    rows: seq<string> := [],
    tags: set<string> := {},
    notes: map<string, Rate> := map[]
  )

  function Appended(last: string, rest: seq<string> := []): seq<string> {
    rest + [last]
  }

  function Tagged(tag: string, others: set<string> := {}): set<string> {
    others + {tag}
  }

  function Rated(key: string, rate: Rate, known: map<string, Rate> := map[]): map<string, Rate> {
    known[key := rate]
  }

  function Titled(text: string, prefix: string := []): string {
    prefix + text
  }

  function Worded(words: Words := []): Words {
    words
  }

  function Unpacked(box: Box<string> := Box([])): seq<string> {
    box.items
  }

  function Chosen(choice: Option<seq<string>> := Some([])): Option<seq<string>> {
    choice
  }

  function Alone(last: string): seq<string> {
    Appended(last)
  }

  function Blank(name: string): Sheet {
    Sheet(name)
  }
}
