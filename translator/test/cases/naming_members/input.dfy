// Names that meet a member of a Dart object, the parameter of `==`, or the word `get`.
module Members {
  datatype Pair = Pair(this_: string, other: string)

  datatype Digest = Digest(hashCode: string, toString: string, get: string)

  datatype Source = Cache(get: string) | Network(get: string, retry: bool)

  function Swap(pair: Pair): Pair {
    Pair(pair.other, pair.this_)
  }

  function Get(source: Source): string {
    source.get
  }

  function CodeOf(digest: Digest): string {
    match digest
    case Digest(hashCode, _, get) => hashCode + get
  }

  function Label(source: Source): string {
    match source
    case Cache(key) => key
    case Network(key, retry) => if retry then key + "?" else key
  }

  function Relabel(digest: Digest): Digest {
    Digest(digest.toString, digest.hashCode, digest.get)
  }
}
