// What can read the heap is outside the subset, also where it reads nothing.
module Heap {
  export provides Zero

  function Zero(): int { 0 }

  function Ignored(f: int ~> int, n: int): int { n } // refused

  function Increment(x: int): int { x + 1 }

  function Returned(): int ~> int { Increment } // refused

  type Reader = int ~> int // refused

  function Bound(n: int): int {
    var f: int ~> int := Increment; // refused
    f(n)
  }

  function Taken(n: int): int { ((g: int ~> int) => 1)(Increment) + n } // refused

  function Read(n: int): int { ((x: int) reads {} => x + 1)(n) } // refused
}
