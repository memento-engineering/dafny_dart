// Generic code may keep a value of its type parameter where it is compared by content.
module Generic {
  export provides Zero

  datatype Box<T> = Box(value: T)

  function Zero(): int { 0 }

  function Id<T>(x: T): T { x }

  function Written(f: int -> int): int -> int { Id<int -> int>(f) } // refused

  function Inferred(f: int -> int): int -> int { Id(f) } // refused

  function Boxed(box: Box<int -> int>): int { 0 } // refused
}
