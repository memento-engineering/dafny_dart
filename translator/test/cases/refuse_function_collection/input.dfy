// Collections are compared by content, and a function has only identity.
module Collections {
  export provides Zero

  function Zero(): int { 0 }

  function Listed(fs: seq<int -> int>): int { 0 } // refused

  function Keyed(fs: map<int, int -> int>): int { 0 } // refused

  function Nested(fs: seq<seq<int -> int>>): int { 0 } // refused
}
