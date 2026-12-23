// A quantifier is compiled only when its variable is drawn from a collection with `<-`.
module Quantified {
  predicate AllPositive(numbers: seq<int>) {
    forall i :: 0 <= i < |numbers| ==> numbers[i] > 0
  }
}
