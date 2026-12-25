// A Rational is no Dart constant, so a literal of type real cannot be a pattern.
module Halves {
  function IsHalf(x: real): bool {
    match x
    case 0.5 => true
    case _ => false
  }
}
