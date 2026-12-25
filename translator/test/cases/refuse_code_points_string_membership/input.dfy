// With --code-points a string is still not searched, by an operator or by a quantifier.
module Texts {
  predicate HasSlash(text: string) {
    '/' in text
  }

  predicate OnlySlashes(text: string) {
    forall c <- text :: c == '/'
  }
}
