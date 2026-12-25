// With --code-points a string has slices, and one without bounds is the string itself.
module Slices {
  function Copy(text: string): string {
    text[..] // refused
  }
}
