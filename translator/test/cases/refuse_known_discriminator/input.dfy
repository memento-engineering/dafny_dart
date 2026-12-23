// The second test is always true.
module Twice {
  datatype Option<T> = None | Some(value: T)

  predicate Has(option: Option<int>, flag: bool) {
    option.Some? && (flag || option.Some?)
  }
}
