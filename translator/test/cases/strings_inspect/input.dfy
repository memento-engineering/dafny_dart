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
      Names, NameOf, FirstOf, FirstOrDash, LaterOf, IsAllSpaces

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

  // A loop over a string keeps the while form, where one over a sequence is a for-in loop.
  predicate IsAllSpaces(text: string)
    decreases |text|
  {
    if |text| == 0 then true
    else if text[0] != ' ' then false
    else IsAllSpaces(text[1..])
  }
}

// Generic code that takes a character, or something that holds characters.
module Generics {
  export
    reveals Traced, Box, Held, Initial
    provides Kept, TracedOf, FirstPair, BoxedPairs, HeldOf, Held.Get, Held.Listed, GotOf, ListedOf, HasDash

  // A ghost sequence is not in the Dart, so it does not count.
  datatype Traced<T> = Traced(item: T, ghost seen: seq<T>)

  function Keep<T>(item: T, ghost seen: seq<T>): T { item }

  function Kept(text: string): char { if |text| == 0 then ' ' else Keep(text[0], text) }

  function TracedOf(text: string): Traced<char> { Traced(Kept(text), text) }

  // A sequence of pairs of characters is no string.
  datatype Box<T> = Box(items: seq<T>)

  function HeadOf<T>(items: seq<T>, fallback: T): T { if |items| == 0 then fallback else items[0] }

  function Pairs(text: string): seq<(char, char)> { if |text| < 2 then [] else [(text[0], text[1])] }

  function FirstPair(text: string): (char, char) { HeadOf(Pairs(text), ('-', '-')) }

  function BoxedPairs(text: string): Box<(char, char)> { Box(Pairs(text)) }

  // One method holds a sequence. That keeps char out of its calls and not out of the datatype.
  datatype Held<T> = Held(item: T) {
    function Get(): T { item }

    function Listed(): seq<T> { [item] }
  }

  function HeldOf(text: string): Held<char> { Held(Kept(text)) }

  function GotOf(text: string): char { HeldOf(text).Get() }

  function ListedOf(text: string): seq<string> { Held(text).Listed() }

  // A private method may be called on a value with a character, and take one.
  datatype Initial = Initial(mark: char) {
    predicate Shows(c: char) { mark == c }
  }

  predicate HasDash(text: string) { Initial(Kept(text)).Shows('-') }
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

// char converts as a bounded newtype does, and has no wrapper.
module Conversions {
  export
    reveals Code, Digit, Step
    provides CodeAt, IsAscii, CodeOf, FromCode, FromInt, FromLength, FromReal, DigitOf, AsReal, StartsWithCode,
      IsSameCharacter, Multiplied, ThroughChar, ThroughCharAndInt, ThroughInt

  newtype Code = x: int | 0 <= x < 0x80

  newtype Digit = d: int | 0 <= d <= 9

  newtype Step = s: int | -10 <= s <= 10

  function CodeAt(text: string, index: int): int {
    if 0 <= index < |text| then text[index] as int else -1
  }

  predicate IsAscii(text: string) { |text| == 1 && text[0] as int < 0x80 }

  function CodeOf(text: string): Code {
    if IsAscii(text) then text[0] as Code else 0
  }

  function FromCode(code: Code): char { code as char }

  function FromInt(n: int): char { if 0 <= n < 0xD800 then n as char else ' ' }

  function FromLength(text: string): char { if |text| < 0x80 then |text| as char else ' ' }

  function FromReal(r: real): char {
    if r == r.Floor as real && 0.0 <= r < 128.0 then r as char else ' '
  }

  function DigitOf(text: string): Digit {
    if |text| == 1 && '0' <= text[0] <= '9' then (text[0] as int - '0' as int) as Digit else 0
  }

  function AsReal(text: string): real { if |text| == 0 then 0.0 else text[0] as real }

  predicate StartsWithCode(text: string, code: Code) { |text| > 0 && text[0] == code as char }

  // Dart gives the variable of the pattern the type Code, and compares it with a Digit.
  predicate IsSameCharacter(code: Code, digit: Digit) {
    match code as char
    case ' ' => false
    case c => c == digit as char
  }

  // JavaScript has a negative zero, and no conversion lets one through.
  function Multiplied(a: Step, b: Step): char {
    if 0 <= a as int * b as int <= 10 then (a * b) as char else ' '
  }

  function ThroughChar(a: Step, b: Step): Step {
    if 0 <= a as int * b as int <= 10 then ((a * b) as char) as Step else 0
  }

  function ThroughCharAndInt(a: Step, b: Step): Step {
    if 0 <= a as int * b as int <= 10 then (((a * b) as char) as int) as Step else 0
  }

  function ThroughInt(a: Step, b: Step): Step {
    if 0 <= a as int * b as int <= 10 then ((a * b) as int) as Step else 0
  }
}

// A small tokenizer: it walks a string by its index and matches on the characters.
module Tokens {
  export
    reveals Token
    provides Tokenize, IsShout, Unescaped

  datatype Token = Open | Close | Comma | Word(text: string) | Sign(mark: char)

  /** The tokens of [text], without the spaces and line feeds between them. */
  function Tokenize(text: string): seq<Token> { TokensFrom(text, 0) }

  function TokensFrom(text: string, at: nat): seq<Token>
    requires at <= |text|
    decreases |text| - at
  {
    if at == |text| then [] else
      match text[at]
      case '{' => [Open] + TokensFrom(text, at + 1)
      case '}' => [Close] + TokensFrom(text, at + 1)
      case ',' => [Comma] + TokensFrom(text, at + 1)
      case ' ' | '\n' => TokensFrom(text, at + 1)
      case c =>
        if IsLetter(c) then
          var end := WordEnd(text, at + 1);
          [Word(text[at..end])] + TokensFrom(text, end)
        else [Sign(c)] + TokensFrom(text, at + 1)
  }

  predicate IsLetter(c: char) { 'a' <= c <= 'z' || 'A' <= c <= 'Z' }

  function WordEnd(text: string, at: nat): nat
    requires at <= |text|
    ensures at <= WordEnd(text, at) <= |text|
    decreases |text| - at
  {
    if at < |text| && IsLetter(text[at]) then WordEnd(text, at + 1) else at
  }

  /** Whether the last token is an exclamation mark. */
  predicate IsShout(text: string) {
    var tokens := Tokenize(text);
    if |tokens| == 0 then false else
      match tokens[|tokens| - 1]
      case Sign('!') => true
      case _ => false
  }

  /** What the first two characters stand for, where a backslash in front of an n is a line feed. */
  function Unescaped(text: string): string {
    if |text| < 2 then text else
      match (text[0], text[1])
      case ('\\', 'n') => "\n"
      case ('\\', c) => [c]
      case (c, _) => [c]
  }
}
