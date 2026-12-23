// A private `value` is `_value` in Dart, the name of the field of a bounded newtype.
module Names {
  export provides Zero

  newtype value = v: int | 0 <= v <= 10

  function Zero(): int { var zero: value := 0; zero as int }
}
