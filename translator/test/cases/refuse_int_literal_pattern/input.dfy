// Dart has no constant BigInt, so a literal of type int cannot be a pattern.
module Numbers {
  function NameOf(n: int): string {
    match n
    case 0 => "zero"
    case _ => "many"
  }
}
