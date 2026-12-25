// With --code-points the library exports ValueString only when a public signature uses a string. Here
// only a private function does, so the import is there for its body and the export leaves it out.
module Kinds {
  export
    reveals Kind
    provides SameLabel, AllLabelled

  datatype Kind = Updates | Obsoletes | Cites

  function Label(kind: Kind): string {
    match kind
    case Updates => "changes"
    case Obsoletes => "changes"
    case Cites => "names"
  }

  predicate SameLabel(a: Kind, b: Kind) {
    Label(a) == Label(b)
  }

  predicate AllLabelled(kinds: seq<Kind>, wanted: Kind) {
    forall kind <- kinds :: SameLabel(kind, wanted)
  }
}
