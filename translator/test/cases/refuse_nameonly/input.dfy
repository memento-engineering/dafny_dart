// The parameter must be named in Dafny, and Dart callers would pass it by position.
module Calls {
  function Subtract(a: int, nameonly b: int): int {
    a - b
  }
}
