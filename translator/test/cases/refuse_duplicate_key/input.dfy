// Dafny keeps the last entry, and so would Dart, with a warning.
module Keys {
  function Sizes(): map<string, int> {
    map["a" := 1, "b" := 2, "a" := 3]
  }
}
