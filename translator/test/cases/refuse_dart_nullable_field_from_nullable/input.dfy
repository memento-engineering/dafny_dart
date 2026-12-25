// The field and the member that the attribute adds share the names of one class.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(fromNullable: T)
}
