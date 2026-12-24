---
status: accepted
date: 2026-12-24
decision-makers:
  - "claude"
consulted: []
informed: []
register:
  spec: 1
  slug: "dafny-values-finds-set-and-map-elements-through-a-trie-that-never-changes"
  surfaces:
    - "packages/dafny_values/lib/src/hash_trie.dart"
    - "packages/dafny_values/lib/src/value_set.dart"
    - "packages/dafny_values/lib/src/value_map.dart"
  obsoletes: []
  updates:
    - "dafny-values-shares-storage-only-while-stored-positions-never-change"
  obsoleted-by: null
  updated-by: []
  bead: "dfd-b3q"
  legacy-id: null
---

# dafny_values finds the elements of sets and maps through a hash trie that never changes

Without this entry: A later change could make sets and maps faster with a hash table that grows in place, and bring back the wrong answers that two reviews found.

## Context and Problem Statement

`dafny_dart#dafny-values-shares-storage-only-while-stored-positions-never-change` lets sequences
share storage and leaves sets and maps to copy, so a generated loop that builds a set or a map one
element at a time was quadratic. It rejected sharing for them because that needed a hash table that
changes in place while the `==` and `hashCode` of elements, which are foreign code, can run and look
into it. Two reviews had each found a wrong answer in such a table.

## Considered Options

* Copy the set or the map at each step.
* A hash table that grows in place, also one with stored hashes and an index rebuilt from them.
* A persistent hash trie over sequences.

## Decision Outcome

**A set and a map share storage too, and find their elements through a persistent hash trie whose
nodes never change once built.**

1. **The elements stand in sequences, in insertion order.** The sequences share storage under the
   rules of the amended entry.
2. **An addition makes new nodes on one path and shares the others.** No node is written after it is
   built.
3. **Code of the elements runs only while finished structures are read.** It never runs while a
   store grows or a node is made.
4. **An addition publishes its value last.** One that is cut short has published nothing.

This amends rule 5 of the amended entry, which gave sets and maps storage of their own, and the
limit to sequences in its headline. Its rules 1 to 4 stay in force, and so does its rejection of a
hash table that changes in place.

Copying at each step is rejected because a loop is then quadratic. A hash table that grows in place
is rejected in every form: its safety would rest on the order of its writes, which is what failed
twice.

A value that changes after it was made falsifies this decision. So does a lookup made from inside an
element's own code that misses an element which is present.

### Consequences

* Good, because a loop that adds to its own last result no longer copies the set or the map.
* Good, because foreign code has no unfinished structure to look into.
* Bad, because a set or a map takes more memory, and a lookup follows a path where a hash table
  takes one step.
* Bad, because replacing a value, an intersection and a difference stay linear.
* Bad, because elements with equal hash codes are searched one by one.

### Confirmation

The test directory of `packages/dafny_values` holds random runs of sets and maps against the hash
collections of Dart, the reproducers of the two earlier faults, and a test that reads the source of
the trie and fails when a node could change.
