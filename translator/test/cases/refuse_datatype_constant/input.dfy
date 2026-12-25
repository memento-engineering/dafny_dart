// A constant is refused in a datatype as in a module, static or not. The datatype stays usable, and a use
// of the constant is not refused again.
module Crates {
  datatype Crate = Crate(size: int) {
    const Double: int := size * 2

    static const Limit: int := 10

    function Fits(): bool { Double < Limit }
  }

  function Room(crate: Crate): int { Crate.Limit - crate.Double - crate.size }
}
