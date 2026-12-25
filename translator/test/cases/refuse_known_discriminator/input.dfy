// The second test is always true.
module Twice {
  datatype Option<T> = None | Some(value: T)

  predicate Has(option: Option<int>, flag: bool) {
    option.Some? && (flag || option.Some?)
  }
}

// Dart knows the constructor of a hidden field as well.
module Hidden {
  import opened Twice

  export provides Box, Twice, Holds

  datatype Box = Box(content: Option<int>)

  predicate Holds(box: Box, flag: bool) {
    box.content.Some? && (flag || box.content.Some?)
  }
}
