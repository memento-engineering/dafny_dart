# Case study: a decision register's citation graph

The first real use of `dafny_dart` proved the core of [`decisions`][decisions], a tool that manages
decision registers. The spec lives in that repository, in [a package of its own][package] beside
the Dart generated from it. This page says what was proved, how the generated Dart was checked against the
hand-written Dart it replaces, what it cost, and where it was worse.

**In short**

- One rule that mattered is now proved, along with the queries around it.
- On every input compared, the generated code and the hand-written code gave the same answers.
- The first version was much slower and overflowed the stack on large inputs. Both are fixed for
  realistic sizes. Very large inputs are still slow.
- The proof is several times longer than the code, and its first version left real gaps.

## The problem

A *decision register* is a folder of records, one for each decision a team has made. An entry has
a short name (its *slug*), a status, and citations of other entries. An entry can *obsolete*
another, which replaces it entirely, or *update* it, which amends it and leaves it in force.
Together the citations form a graph.

The register answers one question from that graph: which decisions still bind? An entry that
another entry obsoletes is *superseded*, whatever its own status says.

That rule has a trap. Suppose two entries obsolete each other:

```mermaid
flowchart LR
    a[Entry A<br/>status: accepted] -- obsoletes --> b[Entry B<br/>status: accepted]
    b -- obsoletes --> a
```

Each one now looks superseded by the other, and **neither is in force**. Nothing crashes. The
decision has simply vanished. A ring of three or more does the same.

The hand-written tool already had a check that reports such cycles. The questions were whether
that check finds all of them, and whether a register without one can still lose a decision this
way.

## What was proved

The central rule, from [the spec][spec]:

```dafny
  /**
   * The headline: when the check reports no cycle, every superseded entry reaches, by following
   * obsoleted-by steps, an entry that is not superseded.
   */
  lemma SupersededReachesUnsuperseded(graph: Graph, slug: string)
    requires Valid(graph) && ObsoletesCycles(graph) == []
    requires HasSlug(graph.entries, slug) && IsSuperseded(graph, slug)
    ensures exists end :: HasSlug(graph.entries, end)
                          && Reaches(ObsoletedBySteps(graph.edges), slug, end)
                          && !IsSuperseded(graph, end)
```

In words: if the cycle check reports nothing, then from any superseded entry you can follow "was
obsoleted by" and arrive at an entry that nothing obsoletes.

Read it exactly. "Not superseded" is not the same as "in force": the entry you arrive at may have
a status that says it was rejected or deprecated. `Valid` means a graph that `buildGraph`
returned; the rule says nothing about a `Graph` built by hand with its constructor.

The spec also pins:

- **The cycle check.** It reports an entry exactly when that entry is on a cycle. Each cycle is
  reported once, with all its members, in register order. Every entry on a cycle is superseded.
- **Force.** For every status, what an entry's force is when nothing obsoletes it, and that an
  obsoletes citation wins over the status.
- **Building.** `buildGraph` succeeds exactly for a register whose names do not clash and whose
  local citations resolve (when the caller requires that). Otherwise it reports the first
  offence.
- **Queries.** What each query lists, and in which order, and the error for a name that no entry
  has.

The finished spec verifies as `165 verified, 0 errors`, with 81 lemmas.

## What is proved and what is trusted

```mermaid
flowchart TD
    files[/Register files/] --> parse[Read and parse<br/><b>hand-written</b>]
    parse --> adapt[Adapter: convert types,<br/>sort cycles by slug<br/><b>hand-written</b>]
    adapt --> core[Resolve citations, force,<br/>queries, cycle check<br/><b>proved in Dafny</b>]
    core --> adapt
    tools[Translator, dafny_values,<br/>Dafny, Dart compiler<br/><b>trusted</b>] -.-> core
```

The proof covers one box. Reading files, parsing statuses and citations, converting between the
tool's own types and the generated ones, and listing cycle members by slug (as the tool always
has) stay in ordinary Dart. A wrong parse gives a wrong answer that no lemma can see.

## Checked against the hand-written code

A test built both graphs from the same entries and compared everything it could observe: success
or failure and the error, every edge and its order, every query for every entry, and the cycles.

| Input | Compared | Result |
|---|---|---|
| Random graphs of 0 to 30 entries | 20,000 graphs | All agree |
| Random graphs of 200 to 300 entries | 10 graphs | All agree |
| Real registers | 11 registers, 713 entries | All agree |

None of the real registers has a cycle, so agreement about cycles rests on the random graphs.
This is testing, not proof: it says the two agree on these inputs.

An adapter then put the generated code behind the tool's existing interface, and the tool's
existing tests passed on it. No release of the tool carries it yet.

## What mutation testing showed

*Mutation testing* makes many small deliberate bugs, one at a time, and counts how many get
caught. It was run on both sides.

**On the hand-written Dart**, with 36 usable mutants of the graph:

| Checked by | Bugs caught |
|---|---|
| The graph's own unit test | 28 of 36 |
| The tool's whole existing test suite | 31 of 36 |
| That test plus the comparison with the generated code | 36 of 36 |

**On the Dafny**, the question is how many seeded bugs the proof rejects. A bug the proof accepts
marks behaviour that no rule pins down. Changes that Dafny's compiler rejects outright are not
counted.

| | First spec | Strengthened spec |
|---|---|---|
| Decision graph: rejected by the proof | 391 of 426 (91.8%) | 517 of 529 (97.7%) |
| Survived | 35 | 3 |
| Verifier timed out | 0 | 9 |
| Rejected with an error in a lemma | 378 (88.7%) | 454 (85.8%) |
| `histories` example: rejected by the proof | 57 of 63 | 63 of 63 |

The first spec verified without errors and still accepted a version that reports a rejected entry
as binding. "Verified" only means the code meets the rules that were written.

Read the rates with care. The code changed between the two columns, so they count different
mutants. The second column was measured before the function that words error messages was added;
no rule pins its wording, only a test and the comparison with the hand-written code. Some rejections come from a termination or index check, or from a proof step that no
longer fits, not from a rule becoming false, so the rate overstates what the rules pin. The three
survivors each swap the two sides of a `+` where, by reading the code, the order does not reach
any answer.

## Where it was worse

The first generated version had three faults that no proof would have shown:

- Its cycle check took **39 seconds** on a ring of 1,000 entries, where the hand-written one took
  70 ms.
- `buildGraph` **overflowed the stack** at a little over 5,000 entries, which the hand-written
  code handled.
- Every loop that built a list **copied the list at each step**, so one entry with 100,000
  citations took minutes to build and to query.

The fixes were a new cycle search, proved again; a translator that turns tail-recursive functions
into loops, so that no function in the generated graph calls itself; and sequences in the runtime
package that share storage instead of copying.

Now, compiled ahead of time:

| | 1,000 entries | 10,000 entries |
|---|---|---|
| `buildGraph`, no citations | 2 ms | 0.5 s |
| `buildGraph`, each entry obsoletes the one before | 3 ms | 0.5 s |
| `buildGraph`, one entry with that many citations | under 1 ms | 1 ms |
| Cycle check, chain | 10 ms | 0.9 s |
| Cycle check, one ring | 26 ms | 2.6 s |

Two costs remain, and both grow with the square of the register's size:

- **Building.** `buildGraph` keeps an index of the entries in a map, and a map in the runtime
  package copies when an entry is added. At 100,000 entries a build takes minutes, where the
  hand-written code takes under a tenth of a second. Sharing storage for maps and sets was built
  and then taken out again: two reviews each found a way for it to give a wrong answer.
  The runtime library has changed since: adding an entry to a map no longer copies it, and these numbers were not measured again.
- **The cycle check.** It scans every citation for each entry it visits. It is still faster than
  the hand-written check from 1,000 entries up (2.6 s against 16 s on a ring of 10,000) and uses
  far less memory.

These are single runs on one Mac with other work running, so take the sizes of the numbers, not
their last digits. The largest of the real registers has a little over 200 entries, far below the
sizes where any of this shows.

## What it cost

- **Proof.** The spec is about 2,500 lines. Only about the first 550 are the data and code that
  become Dart; the rest states and proves the rules.
- **An adapter.** The generated file is about 1,100 lines, and the adapter is still about three
  quarters the size of the hand-written graph it replaces (284 lines against 393), because the
  tool's existing interface was kept: most types have to be converted on the way in and out.
- **Work beyond the proof.** A proof says nothing about speed. Making the verified code fast
  enough meant a new algorithm, a new proof, and changes to the translator and the runtime
  package, which are trusted and not proved.

## What to take from it

- The proof is worth most where the rule is short and the inputs are graphs.
- Compare the generated code with what it replaces before you switch. It is cheap, and as a test
  of the old code it caught seeded bugs that the unit test missed.
- Seed bugs into your Dafny and see which ones the proof accepts. Each one is a rule you have not
  written.
- Measure speed and depth with large inputs. Dafny does not.

[When to verify, and when not to](when-to-use.md) helps decide whether your own logic is a good
fit.

[decisions]: https://github.com/memento-engineering/decisions
[package]: https://github.com/memento-engineering/decisions/tree/main/cli/dart/decisions_graph
[spec]: https://github.com/memento-engineering/decisions/blob/main/cli/dart/decisions_graph/spec/DecisionGraph.dfy
