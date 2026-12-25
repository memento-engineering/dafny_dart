// Inside its class the method would hide the function of the module.
module Crates {
  function Twice(size: int): int { size * 2 }

  datatype Crate = Crate(size: int) {
    function Twice(): int { size * 2 }
  }
}
