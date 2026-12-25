---
status: accepted
date: 2026-12-25
decision-makers:
  - "Nico Spencer"
consulted: []
informed: []
register:
  spec: 1
  slug: "agents-md-is-the-one-instruction-file-and-stays-light"
  surfaces:
    - "AGENTS.md"
    - "tool/check_agent_files.sh"
    - "tool/check_agent_files_test.sh"
  obsoletes: []
  updates: []
  obsoleted-by: null
  updated-by: []
  bead: "dfd-low"
  legacy-id: null
---

# AGENTS.md is the one instruction file for agents, and stays light

Without this entry: A tool or a person could add a second instruction file again, or grow this one into a list of past mistakes, and agents would then read different or outdated rules.

## Context and Problem Statement

The repository had two instruction files for agents. `AGENTS.md`, the file of the open standard, held
generated blocks about the issue tracker and general shell advice, and said nothing about this
repository. `CLAUDE.md` held the layout, the commands and the rules. One of its rules, on strings,
was out of date, because it repeated what the subset reference says.

## Decision Outcome

**`AGENTS.md` is the one instruction file for agents in this repository, and it stays light.** (Nico
Spencer's ruling, 2026-12-25.)

1. **There is no second file.** A file for one harness is justified only by instructions for that
   harness alone, and this repository has none.
2. **The file has at most 80 lines.** It says what the repository is, how it is laid out, which
   commands to run and which rules hold.
3. **A rule stands in it only when an agent must know it before it starts and no tool tells it.** The
   file does not collect rules from past mistakes.
4. **It links and does not repeat.** The subset reference says what the translator accepts, and the
   programs for issues and for decisions say how to use them.

The bound of 80 lines and the check that holds it were chosen when the work was filed. They are not
the owner's words.

### Consequences

* Good, because every agent reads the same instructions, and a rule is written once.
* Bad, because a harness that does not read `AGENTS.md` gets no instructions.
* Bad, because a tool that writes its own file again fails the gate until someone removes the file.

This entry is wrong if an agent that reads only this file misses something it had to know before it
started, or if a harness in use here needs instructions of its own.

### Confirmation

`tool/check_agent_files.sh`, which `tool/gate.sh` runs, fails on a second file and on a file that is
missing or too long. Whether a rule belongs in the file is judged in review.
