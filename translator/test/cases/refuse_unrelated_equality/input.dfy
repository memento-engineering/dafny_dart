// After the test Dart knows that the two sides have different classes.
module Unrelated {
  datatype Option<T> = None | Some(value: T)

  predicate Never(option: Option<int>) {
    option.Some? && option == None
  }
}

// Dart knows the class of a hidden field as well.
module Hidden {
  import opened Unrelated

  export provides Box, Unrelated, Holds

  datatype Box = Box(content: Option<int>)

  predicate Holds(box: Box) {
    box.content.Some? && box.content == None
  }
}

// Dart infers what a lambda returns that is called where it stands.
module Applied {
  import opened Unrelated

  predicate Single(n: int) { ((m: int) => Some(m))(n) == None }

  predicate Paired(n: int) { ((m: int) => (Some(m), m))(n) == (None, n) }
}
