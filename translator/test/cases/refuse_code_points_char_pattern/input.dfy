// Characters never make a match complete, so a wildcard or a variable has to cover the rest. Two spellings of
// one character are one pattern: what is missing in the second match is every other character, and not a
// value beside 'a'.
module Letters {
  export

  function Name(c: char): string
    requires c == 'a' || c == 'b'
  {
    match c // refused
    case 'a' => "first"
    case 'b' => "second"
  }

  function Spelled(c: char, isLast: bool): string
    requires c == 'a' && isLast
  {
    match (c, isLast) // refused
    case ('a', true) => "last"
    case ('\U{61}', false) => "not last"
  }
}
