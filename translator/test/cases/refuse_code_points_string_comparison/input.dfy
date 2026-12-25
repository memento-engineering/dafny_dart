// With --code-points the prefix comparison of two strings is still refused.
module Texts {
  predicate StartsWith(text: string, start: string) {
    start <= text
  }

  predicate StartsLonger(text: string, start: string) {
    start < text
  }
}
