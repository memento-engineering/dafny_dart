// Empty collections as default values, each with a type parameter of the function in its type: at the
// top, below the top, and inside a constructor call. A Dart constant cannot have one as a type argument.
module Generic {
  datatype Box<T> = Box(items: seq<T>)

  function All<T>(items: seq<T> := []): seq<T> {
    items
  }

  function Rows<T>(rows: map<string, seq<T>> := map[]): map<string, seq<T>> {
    rows
  }

  function Boxed<T>(box: Box<T> := Box([])): Box<T> {
    box
  }

  function Tags<T(==)>(tags: set<T> := {}): set<T> {
    tags
  }
}
