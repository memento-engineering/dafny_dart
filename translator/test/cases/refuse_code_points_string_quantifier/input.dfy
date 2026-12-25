// With --code-points a string is taken apart by its index, and it is no range of a quantifier or a set
// comprehension.
module Texts {
  predicate OnlySlashes(text: string) {
    forall c <- text :: c == '/' // refused
  }

  predicate AnySlash(text: string) {
    exists c <- text :: c == '/' // refused
  }

  predicate NoSlash(text: string) {
    forall c | c in text :: c != '/' // refused
  }

  function Letters(text: string): set<char> {
    set c <- text | c != '/' // refused
  }
}
