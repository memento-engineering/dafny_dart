// A method with statements is refused in a datatype as in a module, also when nothing calls it. The
// datatype and its functions stay usable.
module Crates {
  datatype Crate = Crate(size: int) {
    method Measure() returns (total: int) {
      total := size;
    }

    function Half(): int { size / 2 }
  }

  function HalfOf(crate: Crate): int { crate.Half() }
}
