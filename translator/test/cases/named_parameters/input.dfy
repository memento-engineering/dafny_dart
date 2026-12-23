// A nameonly parameter becomes a required named parameter in Dart, on a function and on a
// constructor. A call names it, in the order of the parameters.
module Named {
  newtype Side = s: int | 1 <= s <= 1000 witness 1

  /** One document of a register. */
  datatype Entry = Entry(
    /** The name it is cited by. */
    nameonly slug: string,
    nameonly file: string,
    nameonly pinned: bool
  )

  datatype Edge = Edge(source: string, target: string, nameonly live: bool)

  datatype Shape = Dot | Box(nameonly width: Side, nameonly height: Side)

  function Make(slug: string, nameonly file: string): Entry {
    Entry(slug := slug, file := file, pinned := false)
  }

  // Named in another order than the parameters.
  function Pin(entry: Entry): Entry {
    Entry(pinned := true, file := entry.file, slug := entry.slug)
  }

  function Link(source: string, target: string, nameonly live: bool): Edge {
    Edge(source, target, live := live)
  }

  function Loop(slug: string): Edge {
    Link(slug, slug, live := true)
  }

  function Square(side: Side): Shape {
    Box(width := side, height := side)
  }

  predicate IsWide(shape: Shape) {
    match shape
    case Dot => false
    case Box(width, height) => width > height
  }

  function Pick<T>(nameonly first: T, nameonly second: T, nameonly wantFirst: bool): T {
    if wantFirst then first else second
  }

  function SlugOr(entry: Entry, nameonly fallback: string): string {
    Pick(first := entry.slug, second := fallback, wantFirst := entry.pinned)
  }

  /** Whether one of [names] is [wanted]. A named parameter of a loop. */
  predicate Has(names: seq<string>, nameonly wanted: string) {
    if |names| == 0 then false
    else if names[0] == wanted then true
    else Has(names[1..], wanted := wanted)
  }
}
