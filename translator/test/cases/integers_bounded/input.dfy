// A newtype over int whose range fits in 53 bits becomes a Dart extension type over int.
module Money {
  /** An amount in cents. */
  newtype Cents = x: int | -0x1F_FFFF_FFFF_FFFF <= x <= 0x1F_FFFF_FFFF_FFFF

  /** A whole percentage, which may be negative. */
  newtype Rate = r: int | -100 <= r < 101

  function Nothing(): Cents {
    0
  }

  function Debt(): Cents {
    -250
  }

  function Negate(amount: Cents): Cents {
    -amount
  }

  predicate IsDebt(amount: Cents) {
    amount < 0
  }

  function Larger(a: Cents, b: Cents): Cents {
    if a >= b then a else b
  }

  function ToCents(rate: Rate): Cents {
    rate as Cents
  }

  function Product(a: Rate, b: Rate): Cents {
    (a as Cents) * (b as Cents) + 1
  }

  function Halve(rate: Rate): Rate {
    rate / 2
  }

  function Quotient(amount: Cents, rate: Rate): Cents {
    if rate == 0 then 0 else amount / (rate as Cents)
  }

  function Remainder(amount: Cents, rate: Rate): Cents {
    if rate == 0 then amount else amount % (rate as Cents)
  }

  function Widen(rate: Rate): int {
    rate as int
  }

  function Narrow(n: int): Rate {
    if -100 <= n <= 100 then n as Rate else 0
  }
}
