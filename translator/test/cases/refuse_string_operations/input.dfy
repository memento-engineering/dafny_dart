// Without --code-points a string cannot be taken apart: Dart counts UTF-16 code units and Dafny counts
// Unicode scalar values. An index is refused for its type.
module Texts {
  function Rest(text: string): string {
    if text == "" then text else text[1..] // refused
  }

  predicate StartsWith(text: string, start: string) {
    start <= text // refused
  }

  predicate StartsLonger(text: string, start: string) {
    start < text // refused
  }

  predicate HasSlash(text: string) {
    '/' in text // refused
  }

  predicate LacksSlash(text: string) {
    '/' !in text // refused
  }

  predicate OnlySlashes(text: string) {
    forall c <- text :: c == '/' // refused
  }

  function Head(text: string): string {
    if text == "" then text else [text[0]] // refused
  }
}
