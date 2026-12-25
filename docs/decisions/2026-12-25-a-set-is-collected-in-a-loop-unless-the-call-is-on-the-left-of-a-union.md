---
status: accepted
date: 2026-12-25
decision-makers:
  - "Nico Spencer"
consulted: []
informed: []
register:
  spec: 1
  slug: "a-set-is-collected-in-a-loop-unless-the-call-is-on-the-left-of-a-union"
  surfaces:
    - "translator/src/Model/Loop.cs"
    - "translator/src/Emit/FunctionEmitter.cs"
  obsoletes: []
  updates:
    - "the-translator-loops-only-what-dafny-classifies-as-tail-recursive"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-51n"
  legacy-id: null
---

# A set is collected in a loop unless the call is on the left of a union

Without this entry: A later change could loop the third form and make it quadratic, or change the order in which a caller sees a set.

## Context and Problem Statement

`dafny_dart#the-translator-loops-only-what-dafny-classifies-as-tail-recursive` kept every function
with a set accumulator recursive, although Dafny classifies such a function as tail recursive. A
function that collects one element of a long sequence at each step then overflows the stack. A set
iterates in insertion order and a Dart caller can see that order, so a loop has to give the same
order as the recursion, and not only the same elements.

## Considered Options

* Every set accumulator stays recursive, as before.
* Every set accumulator becomes a loop, the union with the call on the left included.
* A set accumulator becomes a loop where the order can be kept at the cost of the recursion.

## Decision Outcome

**A set is collected in a loop, unless the recursive call is on the left of a union.** (Nico
Spencer's ruling, 2026-12-25.)

1. **A union with the call on the right becomes a loop.** The loop adds the elements of each step
   behind those it has.
2. **A difference with the call on the left becomes a loop.** The loop collects what is to be
   removed, and removes it from the base at the end.
3. **A union with the call on the left stays recursive.** The function keeps the note in its doc
   comment that a large input can overflow the stack.
4. **One such union is enough.** It keeps the whole function recursive, whatever the other unions of
   the function do.
5. **A loop gives the same set in the same iteration order as the recursion.** Equal content alone is
   not enough.
6. **This updates rules 1 and 2 of the older entry for sets only.** The rest of that entry stands:
   Dafny's verdict decides what may be a loop, and the translator may only keep a function recursive.

The third form stays recursive because of its cost. A loop that keeps the order would have to put
each new element in front, which adds the whole accumulator again at every step. For 100,000 distinct
elements that is about 5 billion additions, where the recursion makes 100,000.

A loop whose result differs from the recursion in content or in order falsifies this decision. So
does a runtime set that can add in front of its elements at the cost of the added ones, because the
reason for the third rule is then gone.

### Consequences

* Good, because a long input no longer overflows the stack in the two forms that become loops.
* Bad, because a long input still can in the third form. An author turns the union around where the
  order does not matter.
* Bad, because a function that becomes a loop is refused when one of its variables has the name of the
  accumulator.
* Bad, because a difference that removes a large set at every step collects that set at every step,
  where the recursion only looks its own elements up in it.

### Confirmation

The golden cases `loops_set_accumulators` and `recursion_kept`, and
`translator/test/test/loops_test.dart`.
