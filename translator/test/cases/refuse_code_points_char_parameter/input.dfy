// A Dart caller could pass an int that is no Unicode scalar value where a public function says char, at any
// depth of the type. A string holds nothing else, so it is no such parameter.
module Marks {
  export provides Mark

  type Mark = char
}

module Letters {
  import Marks

  type Letter = char

  datatype Token = Word(text: string) | Sign(mark: char)

  function Doubled(letter: char): string { // refused
    [letter, letter]
  }

  predicate Holds(letters: set<char>) { // refused
    'a' in letters
  }

  predicate IsWord(token: Token) { // refused
    token.Word?
  }

  function Named(named: Letter): string { // refused
    [named]
  }

  function Marked(mark: Marks.Mark): seq<Marks.Mark> { // refused
    [mark]
  }

  function Paired(pair: (int, char)): int { // refused
    pair.0
  }

  // The value that a method is called on counts as a parameter. A string in it is no character.
  datatype Label = Label(text: string, mark: char) {
    function Shown(): string { text } // refused

    static function Of(sign: char): Label { Label("", sign) } // refused
  }

  datatype Name = Name(text: string) {
    function Full(): string { text }
  }

  function First(text: string): char {
    if text == "" then ' ' else text[0]
  }
}
