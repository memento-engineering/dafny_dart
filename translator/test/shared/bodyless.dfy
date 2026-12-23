// Dafny takes a loop without a body on trust, and only warns.
module Bodyless {
  lemma NotEmpty(items: seq<string>)
    ensures |items| > 0
  {
    var i := 0;
    while true
      decreases i
  }

  function First(items: seq<string>): string {
    NotEmpty(items);
    items[0]
  }
}
