// A default value that is no Dart constant for another reason than a string: with --code-points the
// reason does not name a string among the constants.
module Numbers {
  function Next(value: int, step: int := 1): int {
    value + step
  }
}
