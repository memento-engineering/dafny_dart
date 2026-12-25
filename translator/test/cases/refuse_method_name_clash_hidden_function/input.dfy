// In the class the field would hide the function of the module from the methods. That holds whether or
// not one of them calls it.
module Crates {
  function Total(size: int): int { size }

  datatype Crate = Crate(total: int) {
    function Half(): int { total / 2 }
  }
}
