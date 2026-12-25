// The names are compared as Dart names: the method would be fromNullable too.
module Options {
  datatype {:dart_nullable} Option<T> = None | Some(value: T) {
    predicate FromNullable() { this.None? }
  }
}
