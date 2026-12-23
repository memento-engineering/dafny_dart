// The accumulator of a loop is a variable named acc. This library has a function of that name, so
// the accumulator gets an underscore, as any other variable would.
module Ledger {
  function Acc(values: seq<int>): int {
    Sum(values)
  }

  function Sum(values: seq<int>): int {
    if |values| == 0 then 0 else values[0] + Sum(values[1..])
  }
}
