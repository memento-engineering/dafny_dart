// Dart reads `a < b, c > (d)` between commas as the start of a generic call, so the first comparison
// gets parentheses. A list that cannot be misread gets none. Dafny has the same trap, which is why
// some comparisons have parentheses here too; the Dart does not depend on them.
module Lists {
  predicate Both(left: bool, right: bool) {
    left && right
  }

  predicate Call(a: int, b: int, c: int) {
    Both((a < b), c > (a + b) * c)
  }

  predicate Plain(a: int, b: int, c: int) {
    Both(a < b, c > a)
  }

  predicate Reversed(a: int, b: int, c: int) {
    Both(c > (a + b) * c, a < b)
  }

  predicate Deeper(a: int, b: int, c: int, flag: bool) {
    Both((flag && a < b), flag || c > (a + b) * c)
  }

  function Elements(a: int, b: int, c: int): seq<bool> {
    [(a < b), a == b, c > (a + b) * c]
  }

  function Pair(a: int, b: int, c: int, flag: bool): (bool, bool) {
    ((a < b), c > if flag then a else b)
  }

  function Entries(a: int, b: int, c: int): map<bool, bool> {
    map[true := (a < b), (c > (a + b) * c) := false]
  }

  newtype Bound = b: int | 0 <= b <= 2

  function Slice(names: seq<string>, a: int, b: int, c: int): seq<string> {
    var none: Bound := 0;
    var one: Bound := 1;
    if |names| < 2 then names
    else names[if a < b then none else one .. if c > (a + b) * c then one else 2]
  }
}
