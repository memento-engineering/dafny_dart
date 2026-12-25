// The attribute belongs on a datatype: not on a function, not on a constructor, not on a newtype.
module OnFunction {
  function {:dart_nullable} Some(): bool { true }
}

module OnConstructor {
  datatype Some = {:dart_nullable} Some(value: string)
}

module OnNewtype {
  newtype {:dart_nullable} Some = x: int | 0 <= x < 10
}
