// Generic code holds a seq<T> as a ValueSeq, and a string is a ValueString, so char is no type argument there.
module Generic {
  type Letter = char

  datatype Box<T> = Box(items: seq<T>)

  datatype Shelf<T> = Bare | Stacked(box: Box<T>, rest: Shelf<T>)

  function Head<T>(items: seq<T>, fallback: T): T {
    if |items| == 0 then fallback else items[0]
  }

  function Twice<T>(item: T): seq<T> { [item, item] }

  function Count<T>(box: Box<T>): int { |box.items| }

  function Size<T(==)>(pair: (int, set<seq<T>>)): int { pair.0 + |pair.1| }

  // The methods are judged by themselves, so Cell<char> is accepted.
  datatype Cell<T> = Cell(item: T) {
    function Listed(): seq<T> { [item] }

    static function Of(items: seq<T>, fallback: T): Cell<T> { Cell(Head(items, fallback)) }
  }

  function First(text: string): char {
    Head(text, ' ') // refused
  }

  function FirstLetter(text: string): Letter {
    Head<Letter>(text, ' ') // refused
  }

  function Boxed(text: string): Box<char> { // refused
    Box(text)
  }

  function Empty(): Shelf<char> { // refused
    Bare
  }

  function Doubled(text: string): string {
    if text == "" then text else Twice(text[0]) // refused
  }

  function Counted(): int {
    Count<char>(Box([])) // refused
  }

  function Sized(text: string): int {
    Size((1, {text})) // refused
  }

  function Single(cell: Cell<bool>): string {
    Cell(if cell.item then 'y' else 'n').Listed() // refused
  }

  function Celled(text: string): Cell<char> {
    Cell.Of(text, ' ') // refused
  }
}
