// The attribute takes no argument. The datatype has the right shape, so that is the only fault.
module Options {
  datatype {:dart_nullable 1} Option<T> = None | Some(value: T)
}
