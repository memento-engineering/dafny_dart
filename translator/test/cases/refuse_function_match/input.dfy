// Dart matches on data, and a function is none.
module Matched {
  export provides Zero

  function Zero(): int { 0 }

  function Chosen(f: int -> int, n: int): int { match f case g => g(n) } // refused
}
