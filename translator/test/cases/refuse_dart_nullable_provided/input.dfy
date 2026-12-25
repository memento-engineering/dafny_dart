// The export set hides how an Option is built, and the conversion would hand that out.
module Options {
  export provides Option, First

  datatype {:dart_nullable} Option<T> = None | Some(value: T)

  function First(): Option<string> { Some("first") }
}
