// Every proof step that may stand in front of a compiled expression, in a function whose result
// does not depend on any of them.
module Steps {
  export
    provides Reveals, AssertsBy, Calls, Picks, Drops, Joined

  ghost predicate {:opaque} Small(names: seq<string>) {
    |names| <= 1
  }

  lemma SmallTail(names: seq<string>)
    requires |names| <= 2
    ensures |names| > 0 ==> |names[1..]| <= 1
  {
  }

  function Reveals(names: seq<string>): seq<string> {
    if |names| > 1 then []
    else
      reveal Small();
      assert Small(names);
      names
  }

  function AssertsBy(names: seq<string>): seq<string> {
    assert names + [] == names by {
      assert |names + []| == |names|;
    }
    names
  }

  function Calls(names: seq<string>): string {
    if |names| == 0 || |names| > 2 then ""
    else
      SmallTail(names);
      assert |names[1..]| <= 1;
      names[0]
  }

  function Picks(names: set<string>): bool {
    if |names| == 0 then false
    else
      ghost var some :| some in names;
      assert some in names;
      true
  }

  // A variable that only a proof step uses goes, and so does the call behind it.
  function Drops(names: seq<string>): seq<string> {
    var tail := Calls(names);
    assert |tail| >= 0;
    var twice := names + names;
    assert |twice| == 2 * |names|;
    names
  }

  // A private function may take a nat, and a ghost argument that is computed disappears.
  function Repeated(name: string, times: nat, ghost bound: nat): seq<string>
    requires times <= bound
    decreases times
  {
    if times == 0 then [] else [name] + Repeated(name, times - 1, bound + 1)
  }

  function Joined(name: string): seq<string> {
    Repeated(name, 3, 3 + |name|)
  }
}
