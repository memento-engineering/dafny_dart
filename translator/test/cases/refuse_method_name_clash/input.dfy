// Every clash between a function declared in a datatype and another name of its Dart class or of the
// library. Dafny keeps all of these apart. The cases whose names start with this one pin the messages.
module Clashes {
  function Twice(size: int): int { size * 2 }

  // The field of any constructor, also for a static function.
  datatype Crate = Open(size: int, lid: string) | Shut {
    function Size(): int { 1 }

    static function Lid(): string { "lid" }
  }

  // What every Dart object has.
  datatype Parcel = Parcel(weight: int) {
    function ToString(): string { "parcel" }

    function HashCode(): int { weight }

    function RuntimeType(): string { "Parcel" }

    static function NoSuchMethod(): int { 0 }
  }

  // Two functions, one of them static.
  datatype Slot = Slot(content: int) {
    function GetOr(): int { content }

    static function getOr(): int { 0 }
  }

  // A value of the enum, and what every Dart enum has.
  datatype Light = Red | Green {
    function red(): int { 1 }

    function Values(): int { 2 }

    static function Index(): int { 0 }
  }

  // A function, a type and the class of a constructor of the library.
  datatype badge = badge(text: string)

  datatype Shape = circle(radius: int) | Square(side: int)

  datatype Pair = Pair(first: int, second: int) {
    function Twice(): int { first * 2 }

    function Badge(): string { "pair" }

    static function Circle(): int { 0 }
  }

  // A field of a final class, a shared getter of a sealed class and an enum value. The functions of the
  // library are hidden whether or not a method calls them.
  function Total(number: int): int { number }

  datatype Sum = Sum(total: int) {
    function Half(): int { total / 2 }
  }

  datatype Tree = Leaf(total: int) | Node(total: int, left: Tree) {
    function Third(): int { total / 3 }
  }

  function amber(): int { 3 }

  datatype Lamp = Amber | Blue {
    predicate IsBlue() { Blue? }
  }

  // An enum value can hide a type of the library too.
  datatype Mark = Badge | Stamp {
    predicate IsStamp() { Stamp? }
  }

  // A member that the translator or Dart declares in the class that holds the methods.
  function HashCode(number: int): int { number }

  function ToString(number: int): string { "number" }

  function Values(): seq<int> { [1] }

  // A type parameter of the datatype, or of a function, and a function.
  datatype Box<item> = Box(content: item) {
    function Item(): item { content }

    function Swapped<rest>(content: rest): Box<rest> { Box(content) }

    function Rest(): int { 0 }
  }

  // Two type parameters that are TPrime in Dart.
  datatype Case<T'> = Case(content: T') {
    function With<TPrime>(extra: TPrime): (T', TPrime) { (content, extra) }
  }
}

// A hidden field and a private function both have an underscore in front.
module Hidden {
  export provides Till, Till.Open

  datatype Till = Till(coins: int) {
    static function Open(): Till { Till(Coins(0)) }
  }

  function Coins(number: int): int { number }
}

// The same for a hidden field and a private function of the datatype itself.
module HiddenMember {
  export provides Purse, Purse.Filled

  datatype Purse = Purse(money: int) {
    function Filled(): int { Money() }

    function Money(): int { money }
  }
}
