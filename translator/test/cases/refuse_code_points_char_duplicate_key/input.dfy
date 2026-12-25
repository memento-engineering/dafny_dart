// A character is an int literal in Dart, which reports a key that a map has twice. It is one key, however it
// is spelled, also as a converted number.
module Keys {
  function Ranks(): map<char, int> {
    map['a' := 1, 'b' := 2, 'a' := 3] // refused
  }

  function Spelled(): map<char, int> {
    map['a' := 1, '\U{61}' := 2] // refused
  }

  function Converted(): map<char, int> {
    map['a' := 1, 97 as char := 2] // refused
  }
}
