// A recursive call under the + of two sequences or two strings becomes a loop as well. The
// accumulator grows at its end when the call is on the right, and at its start when it is on the
// left, so the elements keep their order.
module Lists {
  datatype Edge = Edge(source: string, target: string)

  /** The source of each of [edges], in order. */
  function Sources(edges: seq<Edge>): seq<string> {
    if |edges| == 0 then [] else [edges[0].source] + Sources(edges[1..])
  }

  /** The [edges] that start at [source], in order. One branch only calls. */
  function From(edges: seq<Edge>, source: string): seq<Edge> {
    if |edges| == 0 then []
    else if edges[0].source == source then [edges[0]] + From(edges[1..], source)
    else From(edges[1..], source)
  }

  /** The rows of [table] one after the other, and then [last]. */
  function Flat(table: seq<seq<string>>, last: seq<string>): seq<string> {
    if |table| == 0 then last else table[0] + Flat(table[1..], last)
  }

  /** [names] from the last to the first. */
  function Reversed(names: seq<string>): seq<string> {
    if |names| == 0 then [] else Reversed(names[1..]) + [names[0]]
  }

  /** [first], and then the rows of [table] from the last to the first. */
  function Stacked(table: seq<seq<string>>, first: seq<string>): seq<string> {
    if |table| == 0 then first else Stacked(table[1..], first) + table[0]
  }

  /** [names] as a path, each followed by a slash, and then a dot. */
  function Path(names: seq<string>): string {
    if |names| == 0 then "." else names[0] + "/" + Path(names[1..])
  }

  /** [names] joined from the last to the first. */
  function Backwards(names: seq<string>): string {
    if |names| == 0 then "" else Backwards(names[1..]) + names[0]
  }
}
