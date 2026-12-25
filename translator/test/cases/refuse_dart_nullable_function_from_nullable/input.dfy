// Inside the class the member would hide the function. That holds although the datatype has no function
// that could call it, so that adding one never makes an accepted name a refused one.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(value: T)

  function FromNullable(): bool { true }
}
