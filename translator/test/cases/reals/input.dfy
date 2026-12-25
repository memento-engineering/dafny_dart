// The type real is an exact number and not a floating-point one. It becomes Rational.
module Reals {
  /** How many of something there are. */
  newtype Count = c: int | 0 <= c <= 1000

  /** How high something stands. */
  type Level = real

  /** A level that was measured [count] times. */
  datatype Sample = Sample(count: Count, level: Level)

  function OneAndAHalf(): real {
    1.5
  }

  function Two(): real {
    2.0
  }

  function Nothing(): real {
    0.0
  }

  function MinusQuarter(): real {
    -0.25
  }

  function Tenth(): real {
    0.1
  }

  /** Its numerator is too large for a Dart int on the web. */
  function Fine(): real {
    123456789012345678.5
  }

  function Sum(a: real, b: real): real {
    a + b
  }

  function Difference(a: real, b: real): real {
    a - b
  }

  function Product(a: real, b: real): real {
    a * b
  }

  /** [a] divided by [b], and zero when [b] is zero. */
  function Quotient(a: real, b: real): real {
    if b == 0.0 then 0.0 else a / b
  }

  function Opposite(a: real): real {
    -a
  }

  predicate Below(a: real, b: real) {
    a < b
  }

  predicate AtMost(a: real, b: real) {
    a <= b
  }

  predicate Above(a: real, b: real) {
    a > b
  }

  predicate AtLeast(a: real, b: real) {
    a >= b
  }

  predicate Same(a: real, b: real) {
    a == b
  }

  predicate Differs(a: real, b: real) {
    a != b
  }

  function Mixed(a: real, b: real, c: real): real {
    a - b * (c + 1.0)
  }

  function Grouped(a: real, b: real, c: real): real {
    (a - (b - c)) / 2.0
  }

  /** Gives [x] back, because nothing is rounded. */
  function ThirdTimesThree(x: real): real
    ensures ThirdTimesThree(x) == x
  {
    x / 3.0 * 3.0
  }

  /** The [sample] with its level raised by [step]. */
  function Raised(sample: Sample, step: real): Sample {
    Sample(sample.count, sample.level + step)
  }

  /** The level of each of [samples]. */
  function Levels(samples: seq<Sample>): seq<real> {
    if |samples| == 0 then [] else [samples[0].level] + Levels(samples[1..])
  }

  /** [x] halved [steps] times. A tail call with a real is a loop. */
  function Halved(x: real, steps: Count): real
    decreases steps
  {
    if steps == 0 then x else Halved(x / 2.0, steps - 1)
  }

  /** The sum of [values]. An accumulator over a real stays recursive. */
  function Total(values: seq<real>): real {
    if |values| == 0 then 0.0 else values[0] + Total(values[1..])
  }
}
