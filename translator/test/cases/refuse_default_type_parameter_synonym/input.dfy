// An empty collection as a default value, with the type parameter of the function behind a type synonym.
// The synonym is refused as well, and the default value is refused for its own reason.
module Generic {
  type Row<T> = seq<T>

  function Cells<T>(cells: Row<T> := []): seq<T> {
    cells
  }
}
