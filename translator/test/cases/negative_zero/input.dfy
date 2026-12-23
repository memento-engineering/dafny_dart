// JavaScript has a negative zero. A negation is written as a subtraction, and a product that can be
// zero with a negative factor is made plain. Everywhere else the zero is plain already.
module Zeros {
  newtype Rate = r: int | -100 <= r <= 100

  newtype Count = c: int | 0 <= c <= 1000

  function Negate(rate: Rate): Rate {
    -rate
  }

  function NegateZero(): Rate {
    -(0 as Rate)
  }

  function Product(a: Rate, b: Rate): Rate {
    if -10 <= a <= 10 && -10 <= b <= 10 then a * b else 0
  }

  function LessNothing(a: Rate, b: Rate): Rate {
    if -10 <= a <= 10 && -10 <= b <= 10 then a * b - 0 else 0
  }

  function OneMore(a: Rate, b: Rate): Rate {
    if -9 <= a <= 9 && -9 <= b <= 9 then a * b + 1 else 0
  }

  function Doubled(a: Rate): Rate {
    if -50 <= a <= 50 then 2 * a else 0
  }

  function Area(a: Count, b: Count): Count {
    if a <= 30 && b <= 30 then a * b else 0
  }

  function Converted(a: Rate, b: Rate): Count {
    if -10 <= a <= 10 && b == 0 then (a * b) as Count else 1
  }

  function Listed(a: Rate, b: Rate): seq<Rate> {
    if -10 <= a <= 10 && -10 <= b <= 10 then [-a, a * b, -a * b] else []
  }
}
