// A function whose recursive calls are all tail calls becomes a loop. The parameters take their new
// values together, so each new value is computed from the old ones.
module Loops {
  newtype Small = n: int | 0 <= n <= 1000000

  datatype Stack<T> = Empty | Push(top: T, rest: Stack<T>)

  datatype Option<T> = None | Some(value: T)

  /** Whether [wanted] is one of [names]. Only [names] changes. */
  predicate Has(names: seq<string>, wanted: string) {
    if |names| == 0 then false
    else if names[0] == wanted then true
    else Has(names[1..], wanted)
  }

  /** The greatest common divisor. Each new value reads the other parameter. */
  function Gcd(a: Small, b: Small): Small
    decreases b
  {
    if b == 0 then a else Gcd(b, a % b)
  }

  /** How often [n] can be halved before it is 1 or less, added to [count]. */
  function Halvings(n: int, count: int): int
    decreases if n < 0 then 0 else n
  {
    if n <= 1 then count else Halvings(n / 2, count + 1)
  }

  /** The bottom of [stack], or [fallback] for an empty one. */
  function Bottom<T>(stack: Stack<T>, fallback: T): T {
    match stack
    case Empty => fallback
    case Push(top, rest) => Bottom(rest, top)
  }

  /** Gives each of [names] a number from [next] on, and nothing when a name repeats. */
  function Number(names: seq<string>, next: Small, numbers: map<string, Small>): Option<map<string, Small>> {
    if |names| == 0 then Some(numbers)
    else
      var name := names[0];
      if name in numbers || next == 1000000 then None
      else Number(names[1..], next + 1, numbers[name := next])
  }

  /** The first of [names] after the last "--", or [found]. */
  function AfterDashes(names: seq<string>, found: string): string {
    if |names| == 0 then found
    else if names[0] == "--" then AfterDashes(names[1..], "")
    else if found == "" then AfterDashes(names[1..], names[0])
    else AfterDashes(names[1..], found)
  }

  /** Counts [left] down to zero. The ghost parameter is no part of the loop. */
  function {:tailrecursion} Drain(left: Small, ghost steps: nat): Small
    decreases left
  {
    if left == 0 then left else Drain(left - 1, steps + 1)
  }

  /** Counts [left] down to zero. A call in a ghost variable does not count, so this is a loop. */
  function Empties(left: Small): Small {
    if left == 0 then left
    else
      ghost var rest := Empties(left - 1);
      assert rest == rest;
      Empties(left - 1)
  }

  /** Dafny proves that the recursive call is never reached. It changes no parameter. */
  function Settled(level: Small): Small {
    if level < 0 then Settled(level) else level
  }
}
