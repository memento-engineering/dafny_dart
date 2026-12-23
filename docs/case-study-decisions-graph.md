# Case study: a decision register's citation graph

The first real use of `dafny_dart` proved the core of a tool that manages decision registers. The
code is in [`examples/decisions_graph`](../examples/decisions_graph). This page says what was
proved, how the generated Dart was checked against the hand-written Dart it is meant to replace,
what it cost, and where it was worse.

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

The central rule, from [the spec](../examples/decisions_graph/spec/DecisionGraph.dfy):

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

The finished spec verifies as `163 verified, 0 errors`, with 80 lemmas.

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
| Real registers | 11 registers, 709 entries | All agree |

None of the real registers has a cycle, so agreement about cycles rests on the random graphs.
This is testing, not proof: it says the two agree on these inputs.

An adapter then put the generated code behind the tool's existing interface, and the tool's
existing tests passed on it. The adapter lives on a branch. It has not been released.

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
mutants. Some rejections come from a termination or index check, or from a proof step that no
longer fits, not from a rule becoming false, so the rate overstates what the rules pin. The three
survivors each swap the two sides of a `+` where, by reading the code, the order does not reach
any answer.

## Where it was worse

The first generated version had two serious faults. Its cycle check took **39 seconds** on a ring
of 1,000 entries, where the hand-written one took 70 ms. And `buildGraph` **overflowed the
stack** at a little over 5,000 entries, which the hand-written code handled.

The fixes were a new cycle search, proved again, and a translator that turns tail-recursive
functions into loops. No function in the generated graph now calls itself.

Cycle check now:

| Shape | Entries | Dart VM | Compiled to JavaScript (node) |
|---|---|---|---|
| One ring | 200 | 10 ms | 5 ms |
| One ring | 1,000 | 39 ms | 49 ms |
| One ring | 5,000 | 0.9 s | 1.0 s |
| One ring | 20,000 | 64 s | 22 s |
| Chain, each obsoletes the one before | 5,000 | 0.25 s | 0.76 s |
| Chain, each obsoletes the next | 5,000 | 0.33 s | 0.88 s |
| Chain, each obsoletes the next | 20,000 | 26 s | 19 s |
| Separate pairs that obsolete each other | 20,000 | 14 s | 25 s |

`buildGraph` no longer overflows, measured up to 100,000 entries, but its time grows much faster
than the register does:

| Register | 1,000 entries | 10,000 entries | 100,000 entries |
|---|---|---|---|
| No citations, VM | 7 ms | 0.4 s | 4 min |
| No citations, node | 40 ms | 3.6 s | 12 min |
| Chain of obsoletes, VM | 21 ms | 0.9 s | 6 min |
| Chain of obsoletes, node | 60 ms | 5.4 s | 16 min |

An entry with very many incoming citations is slow to query too: at 100,000 of them, one lookup
of who obsoletes or updates an entry and whether it binds took over a minute.

These are single runs on one Mac with other work running, so take the sizes of the numbers, not
their last digits. The hand-written code was not measured above the sizes named here. The largest
of the real registers has a little over 200 entries, far below the sizes where any of this shows.

## What it cost

- **Proof.** The spec is about 2,500 lines. Only about the first 550 are the data and code that
  become Dart; the rest states and proves the rules.
- **An adapter.** The generated file is about 1,100 lines, and the adapter is still three quarters
  the size of the hand-written graph it replaces (297 lines against 393), because the tool's
  existing interface was kept: most types have to be converted on the way in and out.
- **Work beyond the proof.** A proof says nothing about speed. Making the verified code fast
  enough meant a new algorithm and a new proof.

## What to take from it

- The proof is worth most where the rule is short and the inputs are graphs.
- Compare the generated code with what it replaces before you switch. It is cheap, and as a test
  of the old code it caught seeded bugs that the unit test missed.
- Seed bugs into your Dafny and see which ones the proof accepts. Each one is a rule you have not
  written.
- Measure speed and depth with large inputs. Dafny does not.

[When to verify, and when not to](when-to-use.md) helps decide whether your own logic is a good
fit.
