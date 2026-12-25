// A method and a field of any constructor share the names of one class.
module Crates {
  datatype Crate = Open(size: int) | Shut {
    function Size(): int { 1 }
  }
}
