// A string written as a sequence display, and a character beyond U+FFFF typed in each kind of literal.
module Texts {
  function Nothing(): string {
    []
  }

  predicate IsEmpty(text: string) {
    text == []
  }

  function Same(text: string): string {
    text + []
  }

  function Typed(): string {
    "😀é"
  }

  function Verbatim(): string {
    @"😀 \U{41} é"
  }
}
