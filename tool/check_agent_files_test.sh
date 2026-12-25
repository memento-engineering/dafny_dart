#!/usr/bin/env bash
# Tests tool/check_agent_files.sh: tool/check_agent_files_test.sh
# Runs a copy of the script in a small directory for each case, and checks what it prints and how it exits.
# It never reads this repository's own AGENTS.md. Runs every case, names each that fails, and then fails.
# Needs only bash and awk.
set -euo pipefail
if [ "$#" -ne 0 ]; then echo "usage: tool/check_agent_files_test.sh" >&2; exit 64; fi
root="$(cd "$(dirname "$0")/.." && pwd)"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

passed="check_agent_files: AGENTS.md is the one instruction file, and light"
advice="Move what an agent must know before it starts to AGENTS.md, and delete"
claude="check_agent_files: CLAUDE.md exists. $advice CLAUDE.md."
nested="check_agent_files: .claude/CLAUDE.md exists. $advice .claude/CLAUDE.md."
missing="check_agent_files: AGENTS.md is missing."
missing="$missing Write it at the root of the repository, with its layout, commands and rules."
too_long="check_agent_files: AGENTS.md has 81 lines, and at most 80 are allowed."
too_long="$too_long Move detail to docs/ and link it."

failures=0
fail() {
  echo "check_agent_files_test: failed: $1" >&2
  failures=$((failures + 1))
}

# Starts a case in a fresh directory, with a copy of the script and an AGENTS.md of one line.
start() {
  cd "$work"
  rm -rf "$work/repo"
  mkdir -p "$work/repo/tool"
  cp "$root/tool/check_agent_files.sh" "$work/repo/tool/"
  cd "$work/repo"
  echo "# A repository" >AGENTS.md
}

# Writes an AGENTS.md of the given number of lines.
write_lines() { awk -v n="$1" 'BEGIN { for (i = 1; i <= n; i++) print "Line " i "." }' >AGENTS.md; }

# expect <name> <exit code> <standard output> <standard error> [argument...]: the arguments are the script's.
expect() {
  local name="$1" expected="$2" status=0
  # Compared as files, because $( ) would drop extra newlines.
  if [ -n "$3" ]; then printf '%s\n' "$3"; fi >"$work/expected_out"
  if [ -n "$4" ]; then printf '%s\n' "$4"; fi >"$work/expected_err"
  shift 4
  tool/check_agent_files.sh "$@" >"$work/out" 2>"$work/err" || status=$?
  if [ "$status" -ne "$expected" ]; then fail "$name: expected exit code $expected, got $status"; fi
  if ! cmp -s "$work/expected_out" "$work/out"; then
    fail "$name: expected on standard output '$(cat "$work/expected_out")', got '$(cat "$work/out")'"
  fi
  if ! cmp -s "$work/expected_err" "$work/err"; then
    fail "$name: expected on standard error '$(cat "$work/expected_err")', got '$(cat "$work/err")'"
  fi
}

start
expect "a short AGENTS.md alone" 0 "$passed" ""

start
write_lines 80
expect "exactly 80 lines" 0 "$passed" ""

start
write_lines 81
expect "81 lines" 1 "" "$too_long"

start
write_lines 80
printf 'Line 81.' >>AGENTS.md
expect "81 lines without a last newline" 1 "" "$too_long"

start
echo "# Instructions" >CLAUDE.md
expect "a CLAUDE.md" 1 "" "$claude"

start
ln -s no-such-file CLAUDE.md
expect "a CLAUDE.md that is a broken link" 1 "" "$claude"

start
mkdir .claude
echo "# Instructions" >.claude/CLAUDE.md
expect "a .claude/CLAUDE.md" 1 "" "$nested"

start
rm AGENTS.md
expect "no AGENTS.md" 1 "" "$missing"

start
mkdir .claude
echo "# Instructions" >CLAUDE.md
echo "# Instructions" >.claude/CLAUDE.md
write_lines 81
expect "several problems" 1 "" "$claude
$nested
$too_long"

start
expect "an argument" 64 "" "usage: tool/check_agent_files.sh" AGENTS.md

if [ "$failures" -ne 0 ]; then exit 1; fi
echo "check_agent_files_test: every case passed"
