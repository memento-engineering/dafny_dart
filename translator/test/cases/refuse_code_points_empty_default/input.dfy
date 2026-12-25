// With --code-points the empty string is no Dart constant either, also when it is written as a sequence.
module Texts {
  function Ended(text: string, tail: string := []): string {
    text + tail
  }
}
