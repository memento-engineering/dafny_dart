// With --code-points a string can be taken apart, because its Dart counts what Dafny counts: Unicode
// scalar values.

// Length, slices and prefixes, which need no character.
module Slices {
  newtype Count = c: int | 0 <= c <= 1000

  function Length(text: string): int {
    |text|
  }

  predicate IsBlank(text: string) {
    |text| == 0
  }

  predicate SameLength(a: string, b: string) {
    |a| == |b|
  }

  function Counted(text: string): Count {
    if |text| <= 1000 then |text| as Count else 1000
  }

  function Rest(text: string): string {
    if |text| == 0 then text else text[1..]
  }

  function Front(text: string, n: int): string {
    if 0 <= n <= |text| then text[..n] else text
  }

  function Between(text: string, a: int, b: int): string {
    if 0 <= a <= b <= |text| then text[a..b] else ""
  }

  predicate StartsWith(text: string, start: string) {
    start <= text
  }

  predicate StartsLonger(text: string, start: string) {
    start < text
  }
}
