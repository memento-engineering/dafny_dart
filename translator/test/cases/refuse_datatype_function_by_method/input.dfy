// A function declared in a datatype is refused for the reasons that hold in a module. A call of it is not
// refused again, but its receiver and its arguments are still checked.
module Crates {
  datatype Crate = Crate(size: int) {
    function Total(extra: int): int {
      size + extra
    } by method {
      return size + extra;
    }

    function Double(): int { Total(size) }
  }

  function TotalOf(crate: Crate): int { crate.Total(1) }
}
