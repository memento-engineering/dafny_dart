// The loop of an accumulating function needs the name acc for itself.
module Sums {
  function Sum(acc: seq<int>): int {
    if |acc| == 0 then 0 else acc[0] + Sum(acc[1..])
  }

  function Total(values: seq<int>): int {
    if |values| == 0 then 0
    else
      var acc := values[0];
      acc + Total(values[1..])
  }
}
