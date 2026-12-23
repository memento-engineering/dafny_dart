// After the test Dart knows that the two sides have different classes.
module Unrelated {
  datatype Option<T> = None | Some(value: T)

  predicate Never(option: Option<int>) {
    option.Some? && option == None
  }
}
