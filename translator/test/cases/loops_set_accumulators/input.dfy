// A set is collected in a loop when the call is on the right of a union or on the left of a
// difference. With the call on the left of a union, in one place or in all of them, the function
// stays recursive: a loop that keeps the order would add everything collected so far at every step.
module SetAccumulators {
  /** Every one of [names], once. */
  function Distinct(names: seq<string>): set<string> {
    if |names| == 0 then {} else {names[0]} + Distinct(names[1..])
  }

  /** Every one of [names], and then [others]. */
  function DistinctAnd(names: seq<string>, others: set<string>): set<string> {
    if |names| == 0 then others else {names[0]} + DistinctAnd(names[1..], others)
  }

  /** Every one of [names] but [unwanted], once. One branch only calls. */
  function Except(names: seq<string>, unwanted: string): set<string> {
    if |names| == 0 then {}
    else if names[0] == unwanted then Except(names[1..], unwanted)
    else {names[0]} + Except(names[1..], unwanted)
  }

  /** What is left of [start] without [names]. */
  function Without(names: seq<string>, start: set<string>): set<string> {
    if |names| == 0 then start else Without(names[1..], start) - {names[0]}
  }

  /** The empty set without [names]. Under a difference the empty base is written out. */
  function Nothing(names: seq<string>): set<string> {
    if |names| == 0 then {} else Nothing(names[1..]) - {names[0]}
  }

  /** Every one of [names], the last one first. The call is on the left. */
  function Backwards(names: seq<string>): set<string> {
    if |names| == 0 then {} else Backwards(names[1..]) + {names[0]}
  }

  /** Every one of [names], with [last] in front of what follows it. The call is on either side. */
  function EitherSide(names: seq<string>, last: string): set<string> {
    if |names| == 0 then {}
    else if names[0] == last then {names[0]} + EitherSide(names[1..], last)
    else EitherSide(names[1..], last) + {names[0]}
  }
}
