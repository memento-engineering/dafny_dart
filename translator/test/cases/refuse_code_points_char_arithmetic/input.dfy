// + and - on characters are deferred.
module Letters {
  export

  function Later(c: char): char
    requires c < 'a'
  {
    c + 'a' // refused
  }

  function Digit(c: char): char
    requires '0' <= c <= '9'
  {
    c - '0' // refused
  }
}
