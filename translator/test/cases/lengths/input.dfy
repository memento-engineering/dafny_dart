// A length is an int in Dafny. Where it is only compared, indexed with or converted, the Dart
// stays in native integers.
module Lengths {
  newtype Count = n: int | 0 <= n <= 1000000

  predicate IsEmpty<T>(s: seq<T>) {
    |s| == 0
  }

  predicate HasMembers<T>(s: set<T>) {
    |s| > 0
  }

  predicate HasEntries(m: map<string, string>) {
    |m| != 0
  }

  predicate SameLength<T>(a: seq<T>, b: seq<T>) {
    |a| == |b|
  }

  predicate AtMostThree<T>(s: set<T>) {
    |s| <= 3
  }

  predicate MuchShorter<T>(a: seq<T>, b: seq<T>) {
    |a| + 1 < |b|
  }

  function Length<T>(s: seq<T>): nat {
    |s|
  }

  function Combined<T>(a: seq<T>, b: set<T>): nat {
    |a| + |b|
  }

  function Padded<T>(s: seq<T>, extra: int): int {
    |s| + extra
  }

  function Last(s: seq<string>): string {
    if |s| == 0 then "" else s[|s| - 1]
  }

  function WithoutLast(s: seq<string>): seq<string> {
    if |s| == 0 then s else s[..|s| - 1]
  }

  function Nth(s: seq<string>, i: int): string {
    if 0 <= i < |s| then s[i] else ""
  }

  function After(s: seq<string>, i: int): seq<string> {
    if 0 <= i < |s| then s[i + 1..] else []
  }

  function At(s: seq<string>, i: Count): string {
    if i as int < |s| then s[i] else ""
  }

  function Counted<T>(s: set<T>): Count {
    if |s| <= 1000000 then |s| as Count else 1000000
  }
}
