// With --code-points a slice of a string is still refused.
module Texts {
  function First(text: string): string {
    if text == "" then text else text[..1]
  }
}
