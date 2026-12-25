// A generic function that holds a seq<T> is no more a value at char than it can be called at char.
module Letters {
  export provides Doubled

  function Wrapped<T>(x: T): seq<T> { [x] }

  function Apply(f: char -> seq<char>, x: char): string { f(x) }

  function Doubled(text: string): string {
    if text == "" then text else Apply(Wrapped, text[0]) // refused
  }
}
