---
status: accepted
date: 2026-12-23
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "dafny-values-shares-storage-only-while-stored-positions-never-change"
  surfaces:
    - "packages/dafny_values/lib/src/**"
  obsoletes: []
  updates:
    - "generated-collections-are-value-types-from-dafny-values"
  obsoleted-by: null
  updated-by:
    - dafny-values-finds-set-and-map-elements-through-a-trie-that-never-changes
  bead: "dfd-stf"
  legacy-id: null
---

# dafny_values shares storage between sequences only, while a filled position never changes

## Context and Problem Statement

`dafny_dart#generated-collections-are-value-types-from-dafny-values` lists as a cost that appending,
union and map update copy, so that building a result one element at a time is quadratic. Loops made
from recursions do exactly that. Sharing storage removes the copy, and it is only sound under an
invariant that any later change to the package can break.

Sharing was first built for all three collections. Two adversarial reviews each found a way for a
shared set or map to give a wrong answer: an addition cut short while the hash table grew, and then
a lookup from inside an element's `hashCode` or `==`. Neither review found a fault in sequences,
which have no hash table.

## Considered Options

* Copy on every operation.
* Sequences, sets and maps that share a store which only grows.
* Sequences that share such a store, with sets and maps that copy.

## Decision Outcome

**`dafny_values` shares storage between sequences only, and only while what a store holds at a
position never changes and no value reaches past the positions that were filled when it was made.**

1. **A store only grows.** No operation replaces or removes an element.
2. **Only the value at the end of a store grows it;** any other copies.
3. **A value reads and iterates within its own span only.**
4. **Growing a store runs no code of the elements.** Nothing is hashed or compared, so foreign code
   cannot see a store while it changes.
5. **A `ValueSet` and a `ValueMap` have storage of their own,** which never changes once the value
   exists.

The amended entry stays in force: the values are still immutable and compared by content.

Sharing for sets and maps is rejected for now because it needs a hash table that changes in place
while the `==` and `hashCode` of elements can run and look into it.

### Consequences

* Good, because a loop that appends to its own last result takes amortised constant time per
  element.
* Good, because no code of an element runs while shared storage changes.
* Bad, because building a set or a map one element at a time still copies each time and is
  quadratic.
* Bad, because building twice from one sequence still copies.
* Bad, because a sequence keeps alive all the storage it shares.
* Bad, because every new sequence operation has to be checked against this by reading.

### Confirmation

`packages/dafny_values/test/sharing_test.dart` checks random runs of every operation against a model
that always copies, and that no value made along the way has changed at the end.
