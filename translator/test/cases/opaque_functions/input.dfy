// Opacity and the statements that go with it are the verifier's business. So are attributes that
// only steer it.
module Opacity {
  opaque function Next(x: int): int {
    x + 1
  }

  function {:opaque} Twice(x: int): int {
    2 * x
  }

  lemma {:induction false} {:rlimit 100} TwoFollowsOne()
    ensures Next(1) == 2
  {
    reveal Next();
  }

  function Two(): int
    ensures Two() == 2
  {
    reveal Next();
    hide *;
    reveal Next();
    Next(1)
  }

  function Count(names: seq<string>): int
    ensures Count(names) >= 0
  {
    forall i {:trigger names[i]} | 0 <= i < |names|
      ensures names[i] in names
    {
    }
    assert {:split_here} |names| >= 0;
    |names|
  }
}
