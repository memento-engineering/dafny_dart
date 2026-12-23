// The ways to write the range of a bounded newtype, and conversions around it.
module Bounds {
  newtype Closed = n: int | 1 <= n <= 1_000 witness 1

  newtype HalfOpen = n: int | 0 <= n < 0x100

  newtype Strict = n: int | -5 < n < 5

  newtype LeftOpen = n: int | -5 < n <= 5

  newtype Conjunction = n: int | n >= -10 && 10 > n

  function Smallest(): Conjunction {
    -10
  }

  function Middle(n: HalfOpen): HalfOpen {
    if n > 200 then n - 100 else n + 1
  }

  function Signed(n: Strict): string {
    match n
    case -1 => "minus one"
    case 0 => "zero"
    case _ => "other"
  }

  function Same(n: Closed): Closed {
    n as Closed
  }

  function Size(n: HalfOpen): nat {
    n as nat
  }

  function Total(a: HalfOpen, b: int): int {
    a as int + b
  }

  function Clamp(n: int): LeftOpen {
    if n <= 0 then 0 else if n >= 5 then 5 else n as LeftOpen
  }

  function Absolute(n: int): nat {
    (if n < 0 then -n else n) as nat
  }

  predicate InStep(a: HalfOpen, b: Strict) {
    a as int != b as int
  }
}
