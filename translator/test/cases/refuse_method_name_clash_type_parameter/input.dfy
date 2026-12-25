// In Dart a type parameter of a class and a method share a scope.
module Crates {
  datatype Crate<item> = Crate(content: item) {
    function Item(): item { content }
  }
}
