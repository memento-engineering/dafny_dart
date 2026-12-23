// Ghost declarations inside a datatype, and the ghost kinds of predicate, leave no trace.
module GhostMembers {
  datatype Size = Small(amount: int) | Large(amount: int) {
    ghost const limit: int := 4

    ghost predicate Valid() {
      amount > limit
    }

    lemma Same()
      ensures this.amount == amount
    {
    }
  }

  greatest predicate Forever(number: int) {
    Forever(number)
  }

  least predicate Finally(number: int) {
    number == 0 || Finally(number - 1)
  }

  twostate predicate Before(number: int) {
    number > 0
  }

  /** `older` is a mark for the proof. */
  predicate IsLarge(older size: Size) {
    size.Same();
    size.amount > 10
  }
}
