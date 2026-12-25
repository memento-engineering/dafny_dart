// A Rational is no Dart constant, so a real cannot be the default value of a field.
module Samples {
  datatype Sample = Sample(count: int, level: real := 0.5)
}
