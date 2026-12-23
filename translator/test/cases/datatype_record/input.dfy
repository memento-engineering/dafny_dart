// A datatype with one constructor becomes one final class, named after the type.
module Records {
  /** A named thing that may be pinned. */
  datatype Label = MkLabel(name: string, pinned: bool)

  /** A link between two labels. */
  datatype Link = Link(from: Label, to: Label)

  function Pin(item: Label): Label {
    MkLabel(item.name, true)
  }

  function Reverse(link: Link): Link {
    Link(link.to, link.from)
  }

  predicate IsLoop(link: Link) {
    link.from == link.to
  }

  function SourceName(link: Link): string {
    match link
    case Link(MkLabel(name, _), _) => name
  }

  predicate IsLabel(item: Label) {
    item.MkLabel?
  }
}
