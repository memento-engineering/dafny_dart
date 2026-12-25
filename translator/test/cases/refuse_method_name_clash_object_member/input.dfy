// Every Dart object has a toString, which a method of that name would replace.
module Crates {
  datatype Crate = Crate(size: int) {
    function ToString(): string { "crate" }
  }
}
