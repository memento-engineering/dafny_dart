// The same for the fields of a constructor: an empty collection whose type contains a type parameter
// of the datatype, at the top and below it.
module Generic {
  datatype Shelf<T> = Shelf(name: string, items: seq<T> := [])

  datatype Index<T> = Index(name: string, nested: map<string, seq<T>> := map[])

  datatype Labels<T> = Labels(name: string, tags: set<T> := {})
}
