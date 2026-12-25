// Dart matches on data, and a function is none. No pattern takes one apart or out of a tuple.
module Matched {
  export provides Zero

  function Zero(): int { 0 }

  function Chosen(f: int -> int, n: int): int { match f case g => g(n) } // refused

  function Increment(x: int): int { x + 1 }

  function Unpacked(n: int): int {
    var (f, m) := // refused, a variable in a pattern
      (Increment, n); // refused, a tuple
    f(m)
  }
}
