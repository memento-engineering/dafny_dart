// With --code-points a string is no default value, and every other default is what it is without the
// option: a bool, an enum value, a bounded newtype's literal, an empty collection, one of strings among
// them, and a constructor call of such values.
module Defaults {
  newtype Rate = r: int | -100 <= r <= 100

  datatype Kind = Obsoletes | Updates

  datatype Box<T> = Box(items: seq<T>)

  datatype Mode = Mode(strict: bool, kind: Kind)

  datatype Sheet = Sheet(name: string, rows: seq<string> := [], notes: map<string, Rate> := map[])

  predicate Admits(kind: Kind, strict: bool := false, wanted: Kind := Updates) {
    !strict || kind == wanted
  }

  function Limit(rate: Rate, high: Rate := 50): Rate {
    if rate > high then high else rate
  }

  predicate Allows(kind: Kind, nameonly mode: Mode := Mode(true, Updates)) {
    Admits(kind, mode.strict, mode.kind)
  }

  function Unpacked(box: Box<string> := Box([])): seq<string> {
    box.items
  }

  function Tagged(tag: string, others: set<string> := {}): set<string> {
    others + {tag}
  }

  function Blank(name: string): Sheet {
    Sheet(name)
  }
}
