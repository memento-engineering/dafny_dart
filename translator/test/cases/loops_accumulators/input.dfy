// A recursive call under +, - or * with an int result becomes a loop that collects the other
// operands in an accumulator. Dafny calls such a function auto-accumulator tail recursive.
module Sums {
  /** The sum of [values]. The term is on the left of the call. */
  function Sum(values: seq<int>): int {
    if |values| == 0 then 0 else values[0] + Sum(values[1..])
  }

  /** [start] and every one of [values]. The term is on the right of the call. */
  function SumFrom(values: seq<int>, start: int): int {
    if |values| == 0 then start else SumFrom(values[1..], start) + values[0]
  }

  /** [start] less every one of [values]. */
  function Less(values: seq<int>, start: int): int {
    if |values| == 0 then start else Less(values[1..], start) - values[0]
  }

  /** The product of [values]. */
  function Product(values: seq<int>): int {
    if |values| == 0 then 1 else values[0] * Product(values[1..])
  }

  /** How many of [names] are [wanted]. One branch adds, the other only calls. */
  function Count(names: seq<string>, wanted: string): nat {
    if |names| == 0 then 0
    else if names[0] == wanted then 1 + Count(names[1..], wanted)
    else Count(names[1..], wanted)
  }

  /** The sum of the halves of [values], each rounded down. */
  function Halves(values: seq<int>): int {
    if |values| == 0 then 0 else values[0] / 2 + Halves(values[1..])
  }

  /** The sum of [values] again, with the call on either side. */
  function Balance(values: seq<int>): int {
    if |values| == 0 then 0
    else if values[0] < 0 then Balance(values[1..]) + values[0]
    else values[0] + Balance(values[1..])
  }

  /** The sum of every other one of [values]. The calls are in the branches of an if. */
  function Alternate(values: seq<int>, take: bool): int {
    if |values| == 0 then 0
    else (if take then values[0] else 0) + (if take then Alternate(values[1..], false) else Alternate(values[1..], true))
  }
}
