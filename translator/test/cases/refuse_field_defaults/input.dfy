// The rules for the default values of parameters hold for the fields of a constructor as well: a
// field without a default after one that has a default, a positional default next to a nameonly
// field, and a default that is not a Dart constant, a collection with an element.
module Records {
  datatype Pair = Pair(left: string := "", right: string)

  datatype Flagged = Flagged(left: string, right: string := "", nameonly pinned: bool)

  datatype Row = Row(name: string, cells: seq<string> := ["x"])
}

// The rules are the same for a datatype that is only provided.
module Hidden {
  export provides Sheet

  datatype Sheet = Sheet(title: string, cells: seq<string> := ["x"])
}
