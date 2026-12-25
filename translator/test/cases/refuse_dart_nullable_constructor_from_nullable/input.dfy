// Inside the class the member would hide the class of the constructor.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(value: T)

  datatype Source = fromNullable(text: string) | Other(number: int)
}
