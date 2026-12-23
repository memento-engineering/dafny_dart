// `!=` on every kind of value.
module Inequality {
  datatype Light = Red | Green

  datatype Point = Point(x: string, y: string)

  datatype Shape = Dot | Line(from: Point, to: Point)

  predicate Seqs(a: seq<string>, b: seq<string>) {
    a != b
  }

  predicate Sets(a: set<string>, b: set<string>) {
    a != b
  }

  predicate Maps(a: map<string, string>, b: map<string, string>) {
    a != b
  }

  predicate Records(a: Point, b: Point) {
    a != b
  }

  predicate Shapes(a: Shape, b: Shape) {
    a != b
  }

  predicate Tuples(a: (string, Light), b: (string, Light)) {
    a != b
  }

  predicate Integers(a: int, b: int) {
    a != b
  }

  predicate Neither(light: Light, a: seq<string>, b: seq<string>) {
    !(light == Red) && !(a == b)
  }
}
