// The boolean operators. Dafny's implications short-circuit, and so does their Dart.
module Booleans {
  predicate Always() {
    true
  }

  predicate Both(a: bool, b: bool) {
    a && b
  }

  predicate Either(a: bool, b: bool) {
    a || b
  }

  predicate Not(a: bool) {
    !a
  }

  predicate Neither(a: bool, b: bool) {
    !(a || b)
  }

  predicate Mixed(a: bool, b: bool, c: bool) {
    (a || b) && !c
  }

  predicate Implies(a: bool, b: bool) {
    a ==> b
  }

  predicate FollowsFrom(a: bool, b: bool) {
    a <== b
  }

  predicate Same(a: bool, b: bool) {
    a <==> b
  }

  predicate Differ(a: bool, b: bool) {
    a != b
  }

  predicate Chain(a: bool, b: bool, c: bool) {
    a ==> b ==> c
  }

  predicate Unless(a: bool, b: bool) {
    !a ==> b
  }

  predicate Agree(x: string, y: string, z: string) {
    (x == y) <==> (y == z)
  }

  // The right-hand side is evaluated only when the left-hand side holds.
  predicate FirstIsNamed(names: seq<string>) {
    |names| > 0 ==> names[0] != ""
  }

  // The left-hand side is evaluated only when the right-hand side holds.
  predicate FirstIsNamedToo(names: seq<string>) {
    names[0] != "" <== |names| > 0
  }

  predicate NotEmpty(names: seq<string>) {
    !(|names| == 0)
  }
}
