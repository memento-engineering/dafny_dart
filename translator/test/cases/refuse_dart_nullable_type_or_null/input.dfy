// Inside the class the member would hide the type.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(value: T)

  datatype orNull = Only(text: string)
}
