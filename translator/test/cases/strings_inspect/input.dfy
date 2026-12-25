// With --code-points a string can be taken apart, because its Dart counts what Dafny counts: Unicode
// scalar values.

// Length, slices and prefixes, which need no character.
module Slices {
  newtype Count = c: int | 0 <= c <= 1000

  function Length(text: string): int {
    |text|
  }

  predicate IsBlank(text: string) {
    |text| == 0
  }

  predicate SameLength(a: string, b: string) {
    |a| == |b|
  }

  function Counted(text: string): Count {
    if |text| <= 1000 then |text| as Count else 1000
  }

  function Rest(text: string): string {
    if |text| == 0 then text else text[1..]
  }

  function Front(text: string, n: int): string {
    if 0 <= n <= |text| then text[..n] else text
  }

  function Between(text: string, a: int, b: int): string {
    if 0 <= a <= b <= |text| then text[a..b] else ""
  }

  predicate StartsWith(text: string, start: string) {
    start <= text
  }

  predicate StartsLonger(text: string, start: string) {
    start < text
  }
}

// A char is an int. Only private functions take one.
module Characters {
  export
    reveals Option
    provides At, HasSlash, LacksSlash, HasEmoji, Bracketed, Shown, Written, Marks,
      IsDigit, IsInside, IsSpace, NotSpace, LettersOf, OnlyVowels, AnyVowel, Consonants,
      Names, NameOf, FirstOf, FirstOrDash, LaterOf

  datatype Option<T> = None | Some(value: T)

  /** The character at [index], or a question mark. */
  function At(text: string, index: int): char {
    if 0 <= index < |text| then text[index] else '?'
  }

  predicate HasSlash(text: string) { Holds(text, '/') }

  predicate LacksSlash(text: string) { Lacks(text, '/') }

  predicate HasEmoji(text: string) { Holds(text, '\U{1F600}') }

  predicate Holds(text: string, c: char) { c in text }

  predicate Lacks(text: string, c: char) { c !in text }

  function Bracketed(text: string): string { ['['] + text + [']'] }

  function Shown(): string { ['\U{1F600}'] }

  function Written(): string { "\U{1F600}" }

  /** A space, a tab, a line feed, a quote, a backslash, a slash, a star, a tilde, a delete, an accented letter and an emoji. */
  function Marks(): string {
    [' ', '\t', '\n', '\'', '\\', '/', '*', '~', '\U{7F}', 'é', '😀']
  }

  predicate IsDigit(text: string) { |text| == 1 && '0' <= text[0] <= '9' }

  predicate IsInside(text: string) { |text| == 1 && text[0] > 'a' && text[0] < 'z' }

  predicate IsSpace(text: string) { |text| == 1 && text[0] == ' ' }

  predicate NotSpace(text: string) { |text| == 1 && text[0] != ' ' && text[0] >= '!' }

  /** Every character of [text], once. */
  function LettersOf(text: string): set<char>
    decreases |text|
  {
    if |text| == 0 then {} else {text[0]} + LettersOf(text[1..])
  }

  function Vowels(): set<char> { {'a', 'e', 'i', 'o', 'u'} }

  predicate OnlyVowels(text: string) { forall c <- LettersOf(text) :: c in Vowels() }

  predicate AnyVowel(text: string) { exists c <- LettersOf(text) :: c in Vowels() }

  function Consonants(text: string): set<char> {
    set c <- LettersOf(text) | 'a' <= c <= 'z' && c !in Vowels()
  }

  function Names(): map<char, string> { map['{' := "open", '}' := "close"] }

  function NameOf(text: string): string {
    if |text| > 0 && text[0] in Names() then Names()[text[0]] else ""
  }

  function FirstOf(text: string): Option<char> {
    if |text| == 0 then None else Some(text[0])
  }

  function FirstOrDash(text: string): char { GetOr(FirstOf(text), '-') }

  function GetOr<T>(option: Option<T>, fallback: T): T {
    match option
    case None => fallback
    case Some(value) => value
  }

  function LaterOf(text: string): char {
    if |text| < 2 then ' ' else Later(text[0], text[1])
  }

  // The sequence stays inside, so it is a ValueSeq<int> and never a string.
  function Later<T>(first: T, second: T): T { [first, second][1] }
}

// Its synonym of char is only a name to other modules.
module Marks {
  export provides Mark, FirstOr

  type Mark = char

  function FirstOr(text: string): Mark { if |text| == 0 then '-' else text[0] }
}

// A sequence of that synonym is a string all the same.
module Lines {
  import Marks

  function Line(text: string): seq<Marks.Mark> {
    var mark := Marks.FirstOr(text);
    [mark, mark]
  }
}
