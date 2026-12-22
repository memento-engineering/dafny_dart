/** A shape and its area class. */
module Probe {
  newtype Side = x: int | 0 <= x < 0x20_0000_0000_0000

  /** A flat shape. */
  datatype Shape = Square(side: Side) | Rect(w: Side, h: Side) | Empty

  /** Whether [s] has no area. */
  function IsEmpty(s: Shape): bool {
    match s
    case Square(side) => side == 0
    case Rect(w, h) => w == 0 || h == 0
    case Empty => true
  }

  ghost function Spec(s: Shape): bool { IsEmpty(s) }

  lemma EmptyIsEmpty() ensures IsEmpty(Empty) {}
}
