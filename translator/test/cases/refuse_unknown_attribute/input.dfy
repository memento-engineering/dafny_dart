// An attribute that is not on the list is refused wherever it stands, ghost code included.
module Checks {
  lemma Known(x: int)
    ensures x == x
  {
    assert {:brand_new} x == x;
  }

  function One(): int {
    1
  }
}
