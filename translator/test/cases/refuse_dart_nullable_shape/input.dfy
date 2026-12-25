// A nullable value is one value or nothing, so only a datatype of that shape converts to one.
module ThreeConstructors {
  datatype {:dart_nullable} Option<T> = None | Some(value: T) | Unknown
}

module TwoFields {
  datatype {:dart_nullable} Option<T> = Left(value: T) | Right(value: T)
}

module OneConstructor {
  datatype {:dart_nullable} Option<T> = Only(value: T)
}

module TwoFieldsInOne {
  datatype {:dart_nullable} Option<T> = Nothing | Both(first: T, second: T)
}

// A ghost field is erased, so it does not count.
module NoCompiledField {
  datatype {:dart_nullable} Option = Off | On(ghost reason: string)
}
