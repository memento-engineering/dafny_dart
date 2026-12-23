// Dafny takes a constructor with fields without its arguments, deep inside a pattern without a warning.
module Bare {
  datatype Wrapped = Wrapped(size: int)
  datatype Outer = Outer(inner: Wrapped)

  function Two(outer: Outer): int {
    match outer
    case Outer(Wrapped) => 2
  }
}
