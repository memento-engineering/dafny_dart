// A quantifier or a comprehension inside a loop reads the parameters as they are in its own step.
// It has run by the time the parameters take their new values.
module Coverage {
  /** The first of [groups] that holds every one of [wanted], or the empty set. */
  function FirstCovering(groups: seq<set<string>>, wanted: seq<string>): set<string> {
    if |groups| == 0 then {}
    else if forall name <- wanted :: name in groups[0] then groups[0]
    else FirstCovering(groups[1..], wanted)
  }

  /** Whether each of [groups] shares a name with the one before it, [previous] at first. */
  predicate Chained(groups: seq<set<string>>, previous: set<string>, holds: bool) {
    if |groups| == 0 then holds
    else Chained(groups[1..], groups[0], holds && exists name <- groups[0] :: name in previous)
  }

  /** [names] less every name in one of [bans]. */
  function Unbanned(names: set<string>, bans: seq<set<string>>): set<string> {
    if |bans| == 0 then names
    else Unbanned((set name <- names | name !in bans[0]), bans[1..])
  }

  /** How many of [groups] hold every one of [wanted]. */
  function Covering(groups: seq<set<string>>, wanted: seq<string>): int {
    if |groups| == 0 then 0
    else (if forall name <- wanted :: name in groups[0] then 1 else 0) + Covering(groups[1..], wanted)
  }
}
