// With --code-points a string is a ValueString, which is no Dart constant, so it is no default value.
module Texts {
  function Join(a: string, b: string, separator: string := "/"): string {
    a + separator + b
  }
}
