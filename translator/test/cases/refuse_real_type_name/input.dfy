// The runtime library has a Rational, so a Dafny type of that name becomes Rational_ in Dart.
module Fractions {
  datatype Rational = Rational(top: int, bottom: int)

  datatype Rational_ = Rational_(whole: int)
}
