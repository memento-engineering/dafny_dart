// Loops around let, if and match in every nesting, and tail calls that leave arguments out.
module Nested {
  newtype Small = n: int | 0 <= n <= 1000000

  datatype Sign = Plus | Minus | Stop

  type Total = int

  // A tail call in a branch of a branch, and one that leaves an argument to its default.
  function Find(names: seq<string>, wanted: string, strict: bool := false): Small {
    if |names| == 0 then 0
    else if names[0] == wanted then
      if strict then
        if |names| == 1 then 1 else Find(names[1..], wanted, true)
      else 2
    else
      var rest := names[1..];
      if |rest| == 0 then 3 else Find(rest, wanted)
  }

  // The parameters change places.
  function Alternate(left: seq<string>, right: seq<string>, found: string): string
    decreases |left| + |right|
  {
    if |left| == 0 then found else Alternate(right, left[1..], left[0])
  }

  // Whether an element comes twice. The last new value reads the set that the one before it replaces.
  predicate Repeats<T(==)>(items: seq<T>, seen: set<T>, again: bool) {
    if |items| == 0 then again else Repeats(items[1..], seen + {items[0]}, again || items[0] in seen)
  }

  // Every operand of the accumulator reads the parameters of its own step.
  function Run(signs: seq<Sign>, step: int): Total {
    if |signs| == 0 then step * 100
    else
      var sign := signs[0];
      match sign
      case Plus => step + Run(signs[1..], step + 1)
      case Minus => Run(signs[1..], step + 1) + -step
      case Stop => if step > 5 then 0 else step - 1
  }

  // The operand is in front of an if with a branch that has no call.
  function Until(values: seq<int>, limit: int): int {
    if |values| == 0 then 1
    else (if values[0] < limit then Until(values[1..], limit) else limit + 1) - (values[0] + 1)
  }

  function Factors(values: seq<int>): int {
    if |values| == 0 then 2
    else (values[0] + 1) * (var next := values[1..]; if |next| == 0 then values[0] - 1 else Factors(next))
  }

  // Strings and sequences keep their order when a branch without a call ends the loop early.
  function Reverse(names: seq<string>, last: string): string {
    if |names| == 0 then ""
    else (if names[0] == last then "<" + last else Reverse(names[1..], last)) + (names[0] + ",")
  }

  // Another type argument in one call keeps the recursion, also around an accumulator.
  function Depth<T>(item: T, count: Small): int {
    if count == 0 then 0 else 1 + Depth([item], count - 1)
  }
}
