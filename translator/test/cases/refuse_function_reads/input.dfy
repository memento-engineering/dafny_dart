// What can read the heap is outside the subset, also where it reads nothing.
module Heap {
  export provides Zero

  function Zero(): int { 0 }

  function Ignored(f: int ~> int, n: int): int { n } // refused

  function Read(n: int): int { ((x: int) reads {} => x + 1)(n) } // refused
}
