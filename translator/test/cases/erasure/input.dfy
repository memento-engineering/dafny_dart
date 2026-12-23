// Ghost code leaves no trace in the Dart. A function outside the default export set is private,
// and only such a function may have a precondition.
module Erasure {
  export
    reveals Tagged
    provides Make, NameOf, Rename, HeadOr, Twice

  /** A name with an origin that only proofs can see. */
  datatype Tagged = Tagged(name: string, ghost origin: nat)

  ghost function Origin(tagged: Tagged): nat {
    tagged.origin
  }

  ghost predicate NonEmpty(names: seq<string>) {
    |names| > 0
  }

  lemma OriginIsStable(tagged: Tagged)
    ensures Origin(tagged) == tagged.origin
  {
  }

  function Make(name: string): Tagged {
    Tagged(name, 0)
  }

  function NameOf(tagged: Tagged, ghost hint: nat): string {
    tagged.name
  }

  function Rename(tagged: Tagged, name: string): Tagged {
    OriginIsStable(tagged);
    Tagged(name, Origin(tagged))
  }

  /** The first of [names], which must not be empty. */
  function Head(names: seq<string>): string
    requires NonEmpty(names)
  {
    names[0]
  }

  function HeadOr(names: seq<string>, fallback: string): string {
    if |names| == 0 then fallback else Head(names)
  }

  lemma HeadOrIsHead(names: seq<string>, fallback: string)
    requires NonEmpty(names)
    ensures HeadOr(names, fallback) == Head(names)
  {
  }

  function Twice(names: seq<string>): seq<string>
    ensures |Twice(names)| == 2 * |names|
    decreases |names|
  {
    var doubled := names + names;
    ghost var size := |doubled|;
    var copy := names;
    assert copy == names;
    assert size == 2 * |names|;
    calc {
      |doubled|;
    ==
      |names| + |names|;
    }
    doubled
  }
}
