// A bounded newtype is a Dart int, so its base type must be int. Half uses Rate and is not refused again.
module Rates {
  newtype Rate = x: real | 0.0 <= x <= 1.0

  function Half(rate: Rate): real {
    (rate as real) / 2.0
  }
}
