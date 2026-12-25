// A Dart caller could build a Count with a negative BigInt and call a method on it. A static function
// has no receiver, so Zero is accepted.
module Counts {
  datatype Count = Count(total: nat) {
    function Double(): int { total * 2 }

    static function Zero(): Count { Count(0) }
  }
}
