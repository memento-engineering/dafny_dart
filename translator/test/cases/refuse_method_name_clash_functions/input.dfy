// Dafny keeps these two names apart. In Dart both are getOr, also when one of them is static.
module Crates {
  datatype Crate = Crate(size: int) {
    function GetOr(): int { size }

    static function getOr(): int { 0 }
  }
}
