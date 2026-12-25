// A Rational is no Dart constant, so a real cannot be the default value of a parameter.
module Scales {
  function Scale(x: real, factor: real := 1.5): real {
    x * factor
  }
}
