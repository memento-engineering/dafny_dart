// Plain int and nat are unbounded, so they become BigInt.
module Arithmetic {
  function Zero(): int {
    0
  }

  function One(): nat {
    1
  }

  function Two(): int {
    2
  }

  function Dozen(): int {
    12
  }

  function MinusFive(): int {
    -5
  }

  function Limit(): int {
    9007199254740991
  }

  function PastLimit(): int {
    9007199254740992
  }

  function Huge(): int {
    0x1_0000_0000_0000_0000
  }

  function Twice(n: int): int {
    n * 2
  }

  function Negate(n: int): int {
    -n
  }

  function Abs(n: int): nat {
    if n < 0 then -n else n
  }

  function Quotient(a: int, b: int): int {
    if b == 0 then 0 else a / b
  }

  function Remainder(a: int, b: int): int {
    if b == 0 then a else a % b
  }

  predicate InRange(n: int) {
    0 <= n < 100
  }

  predicate IsEven(n: int) {
    n % 2 == 0
  }

  function Mixed(a: int, b: int, c: int): int {
    a - b * (c + 1)
  }

  function Grouped(a: int, b: int, c: int): int {
    a - (b - c)
  }

  function Triangle(n: int): int
    decreases if n <= 0 then 0 else n
  {
    if n <= 0 then 0 else n + Triangle(n - 1)
  }
}
