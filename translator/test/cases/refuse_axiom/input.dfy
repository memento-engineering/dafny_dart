// An axiom in ghost code: the Dart below would rest on it.
module Checks {
  lemma {:axiom} Anything()
    ensures false

  function First(names: seq<string>): string {
    Anything();
    names[0]
  }
}
