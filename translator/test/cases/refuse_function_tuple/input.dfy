// Tuples are compared by content, and a function has only identity.
module Pairs {
  export provides Zero

  function Zero(): int { 0 }

  function First(pair: (int, int -> int)): int { pair.0 } // refused
}
