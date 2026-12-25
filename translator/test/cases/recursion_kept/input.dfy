// Recursion that stays recursion in Dart. A function that calls itself says so in its doc comment.
module Kept {
  newtype Count = c: int | 0 <= c <= 1000

  datatype Tree = Leaf | Node(left: Tree, name: string, right: Tree)

  /** The number of nodes of [tree]. Neither call is a tail call. */
  function Size(tree: Tree): int {
    match tree
    case Leaf => 0
    case Node(left, _, right) => Size(left) + 1 + Size(right)
  }

  /** Whether every one of [names] is [wanted]. The right side of && is no tail call. */
  predicate All(names: seq<string>, wanted: string) {
    |names| == 0 || (names[0] == wanted && All(names[1..], wanted))
  }

  function Total(values: seq<int>): int {
    if |values| == 0 then 0
    else
      var rest := Total(values[1..]);
      if rest < 0 then values[0] else values[0] + rest
  }

  /** The number of [flags], or zero for more than a thousand. The sum is a bounded integer. */
  function Tally(flags: seq<bool>): Count
    ensures Tally(flags) as int <= |flags|
  {
    if |flags| == 0 || |flags| > 1000 then 0 else 1 + Tally(flags[1..])
  }

  /** The [names] as a set. A union with the call on the left is not collected in a loop. */
  function Distinct(names: seq<string>): set<string> {
    if |names| == 0 then {} else Distinct(names[1..]) + {names[0]}
  }

  /** Zero. Each call has another type argument. */
  function Nest<T>(item: T, depth: Count): Count {
    if depth == 0 then 0 else Nest([item], depth - 1)
  }

  /** [names] without its elements. The attribute keeps the recursion. */
  function {:tailrecursion false} Drop(names: seq<string>): seq<string> {
    if |names| == 0 then names else Drop(names[1..])
  }

  /** Zero. The call in the `var` is dropped, and Dafny still counts it. */
  function Down(count: Count): int {
    if count == 0 then 0
    else
      var unused := Down(count - 1);
      assert unused == unused;
      Down(count - 1)
  }

  /** Whether [count] is even. Two functions that call each other are not marked. */
  predicate IsEven(count: Count) {
    if count == 0 then true else IsOdd(count - 1)
  }

  predicate IsOdd(count: Count) {
    if count == 0 then false else IsEven(count - 1)
  }
}
