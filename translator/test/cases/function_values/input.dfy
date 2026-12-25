// Functions as values inside a library. None of them reaches Dart: every public function takes and returns data.
module FunctionValues {
  export provides Shifted, Doubled, Capped, Positive, Total, Wrapped, ScaledBy, Added, Moved, Probed, Share, PriceOr, Chained, Levels, Lifted, LiftedLater, AtOnce

  type Step = int -> int

  datatype Scale = ByFactor(factor: int) {
    function Of(x: int): int { x * factor }

    static function Same<T>(x: T): T { x }
  }

  function Map<A, B>(f: A -> B, s: seq<A>): seq<B>
    decreases s
  {
    if |s| == 0 then [] else [f(s[0])] + Map(f, s[1..])
  }

  function Filter<A>(keep: A -> bool, s: seq<A>): seq<A>
    decreases s
  {
    if |s| == 0 then [] else if keep(s[0]) then [s[0]] + Filter(keep, s[1..]) else Filter(keep, s[1..])
  }

  function Fold<A, B>(f: (B, A) -> B, start: B, s: seq<A>): B
    decreases s
  {
    if |s| == 0 then start else Fold(f, f(start, s[0]), s[1..])
  }

  function Checked<A, B>(f: A --> B, x: A): B
    requires f.requires(x)
  {
    f(x)
  }

  function Add(a: int, b: int): int { a + b }

  function Increment(x: int): int { x + 1 }

  function Single<T>(x: T): seq<T> { [x] }

  function Adder(n: int): Step { (x: int) => x + n }

  function Pick(up: bool): int -> int { if up then Increment else (x: int) => x - 1 }

  function ProbeAt(g: (int -> int) -> int): int { g((x: int) => x + 1) }

  // The lambda reads two parameters that a loop would reassign.
  function Chain(step: int, count: nat, f: int -> int): int -> int
    decreases count
  {
    if count == 0 then f else Chain(step + 1, count - 1, (x: int) => f(x) + step)
  }

  // The call of the function to itself stands inside a lambda.
  function Depth(n: nat): int
    decreases n
  {
    if n == 0 then 0 else 1 + Checked<nat, int>((m: nat) requires m < n => Depth(m), n - 1)
  }

  /** Adds one more than `n` to every element. */
  function Shifted(s: seq<int>, n: int): seq<int> {
    var offset := n + 1;
    Map((x: int) => x + offset, s)
  }

  /** Doubles every element. */
  function Doubled(s: seq<int>): seq<int> {
    var twice := (x: int) => 2 * x;
    Map(twice, s)
  }

  /** The square of every element, and 100 for a larger one. */
  function Capped(s: seq<int>): seq<int> {
    Map((x: int) => (var square := x * x; if square > 100 then 100 else square), s)
  }

  /** The elements above zero. */
  function Positive(s: seq<int>): seq<int> { Filter((num: int) => num > 0, s) }

  /** The sum of the elements. */
  function Total(s: seq<int>): int { Fold(Add, 0, s) }

  /** Every element in a sequence of its own. */
  function Wrapped(s: seq<int>): seq<seq<int>> { Map(Single, s) }

  /** Multiplies every element by `factor`. */
  function ScaledBy(s: seq<int>, factor: int): seq<int> {
    var scale := ByFactor(factor);
    Map(scale.Of, Map(Scale.Same, s))
  }

  /** The sum of two numbers. */
  function Added(n: int, x: int): int { Adder(n)(x) }

  /** The next number, or the one before. */
  function Moved(n: int, up: bool): int { Pick(up)(n) }

  /** Two more than `n`. */
  function Probed(n: int): int { ProbeAt((f: int -> int) => f(f(n))) }

  /** A hundred divided by `parts`, and 0 for no parts. */
  function Share(parts: int): int {
    if parts == 0 then 0 else Checked((d: int) requires d != 0 => 100 / d, parts)
  }

  /** The price of a key, or `fallback` when it has none. */
  function PriceOr(prices: map<int, int>, key: int, fallback: int): int {
    if key in prices then Checked((k: int) requires k in prices => prices[k], key) else fallback
  }

  /** Six more than `n`, through a chain of functions that add 1, 2 and 3. */
  function Chained(n: int): int { Chain(1, 3, (x: int) => x)(n) }

  /** The depth of a recursion that goes through a function value. */
  function Levels(): int { Depth(4) }

  /** Adds every element and one more for each to `total`. The lambda mentions the sequence. */
  function Lifted(s: seq<int>, total: int): int {
    if |s| == 0 then total else Lifted(s[1..], total + Checked((x: int) => x + s[0], 1))
  }

  /** The same, with the element bound in front of the lambda. */
  function LiftedLater(s: seq<int>, total: int): int {
    if |s| == 0 then total else
      var first := s[0];
      LiftedLater(s[1..], total + Checked((x: int) => x + first, 1))
  }

  /** One more than `n`. */
  function AtOnce(n: int): int { ((m: int) => m + 1)(n) }
}
