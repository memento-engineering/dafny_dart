// Dafny keeps these two type parameters apart. In Dart both are TPrime, and one would hide the other.
module Crates {
  datatype Crate<T'> = Crate(content: T') {
    function With<TPrime>(other: TPrime): (T', TPrime) { (content, other) }
  }
}
