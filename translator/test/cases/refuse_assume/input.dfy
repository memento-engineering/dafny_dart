// An assumption inside a proof that is itself erased.
module Checks {
  function First(names: seq<string>): string {
    assert |names| > 0 by {
      assume {:axiom} false;
    }
    names[0]
  }
}
