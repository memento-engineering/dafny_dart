// Dart does not let a class have a type parameter and a member of one name.
module Options {
  datatype {:dart_nullable} Option<orNull> = None | Some(value: orNull)
}
