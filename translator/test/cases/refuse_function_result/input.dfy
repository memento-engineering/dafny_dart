// A public function returns no function: no proof covers a call of it from Dart.
module Results {
  function Adder(n: int): int -> int { (x: int) => x + n } // refused

  // One refusal: the body has the refused type only because the signature asks for it.
  function Steps(): seq<int -> int> { [] } // refused
}
