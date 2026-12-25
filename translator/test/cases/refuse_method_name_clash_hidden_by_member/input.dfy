// The class of a datatype with one constructor declares hashCode itself, so a function of the module with
// that name would be hidden from the methods. That holds whether or not one of them calls it.
module Crates {
  function HashCode(size: int): int { size }

  datatype Crate = Crate(size: int) {
    function Half(): int { size / 2 }
  }
}
