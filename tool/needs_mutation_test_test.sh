#!/usr/bin/env bash
# Tests tool/needs_mutation_test.sh: tool/needs_mutation_test_test.sh
# Builds a small git repository in a temporary directory, makes one commit for each case and checks what
# the script prints and how it exits. Then checks that the mutation workflow always starts and obeys the
# decision. Runs every case, names each that fails, and then fails. Needs only bash and git.
set -euo pipefail
if [ "$#" -ne 0 ]; then echo "usage: tool/needs_mutation_test_test.sh" >&2; exit 64; fi
root="$(cd "$(dirname "$0")/.." && pwd)"
script="$root/tool/needs_mutation_test.sh"
workflow="$root/.github/workflows/mutation.yaml"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# The developer's repository and git configuration must not decide the result.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

library=packages/dafny_values/lib/a.dart
mkdir "$work/repo"
cd "$work/repo"
git -c init.defaultBranch=main init -q
git config user.name "Test"
git config user.email "test@example.invalid"
for path in README.md "$library" packages/dafny_values_other/a.dart tool/bootstrap.sh \
  tool/needs_mutation_test.sh .github/workflows/mutation.yaml; do
  mkdir -p "$(dirname "$path")"
  printf '%s\n' "This is $path." "It has a second line." "It has a third line." >"$path"
done
git add -A
git commit -q -m base
base="$(git rev-parse HEAD)"

failures=0
fail() {
  echo "needs_mutation_test: failed: $1" >&2
  failures=$((failures + 1))
}

# Runs the script, and leaves its output in $work/out and $work/err and its exit code in $status.
run_script() {
  status=0
  "$script" "$@" >"$work/out" 2>"$work/err" || status=$?
}

# expect <true|false> <name> <command...>: the command changes the files of the base commit.
expect() {
  local expected="$1" name="$2"
  shift 2
  git checkout -q --detach "$base"
  "$@"
  git add -A
  git commit -q -m "$name"
  run_script "$base" HEAD
  # Compared as files, because $( ) would drop extra newlines.
  echo "$expected" >"$work/expected"
  if [ "$status" -ne 0 ] || ! cmp -s "$work/expected" "$work/out"; then
    fail "$name: expected $expected and exit code 0, got '$(cat "$work/out")' and $status"
  fi
}

# expect_failure <name> <argument...>: the arguments are the script's.
expect_failure() {
  local name="$1" problem=""
  shift
  run_script "$@"
  if [ "$status" -eq 0 ]; then problem="$problem, exit code 0"; fi
  if [ -s "$work/out" ]; then problem="$problem, output on standard output"; fi
  if [ ! -s "$work/err" ]; then problem="$problem, nothing on standard error"; fi
  if [ -n "$problem" ]; then fail "$name: expected a failure, got ${problem#, }"; fi
}

change() {
  local path
  for path in "$@"; do
    mkdir -p "$(dirname "$path")"
    echo "A new line." >>"$path"
  done
}
# Changes a library file and, sorted after it, files whose names overfill the pipe that git diff writes to.
# A script that stopped reading at the library file would then end git with a broken pipe.
change_many() {
  local i long
  change "$library"
  long="$(printf '%0200d' 0)"
  mkdir -p tool/many
  for ((i = 0; i < 1000; i++)); do : >"tool/many/$long$i"; done
}
move_out() {
  mkdir -p docs
  git mv "$library" docs/a.dart
}

expect true "a changed library file" change "$library"
expect true "a changed tool/bootstrap.sh" change tool/bootstrap.sh
expect true "a changed tool/needs_mutation_test.sh" change tool/needs_mutation_test.sh
expect true "a changed mutation workflow" change .github/workflows/mutation.yaml
expect true "a library file changed between other files" change README.md "$library" tool/other.sh
expect true "a library file changed before a long list of others" change_many
expect true "a deleted library file" git rm -q "$library"
expect true "a library file moved out unchanged" move_out
expect true "a library file with a non-ASCII name" change packages/dafny_values/lib/café.dart
expect false "only README.md changed" change README.md
expect false "only packages/dafny_values_other changed" change packages/dafny_values_other/a.dart

expect_failure "an unknown commit" 0123456789012345678901234567890123456789 "$base"
expect_failure "a missing second argument" "$base"
expect_failure "no argument"

# The workflow. dafny_values is a required check: a pull request would wait without end for a run that a
# filter holds back, and GitHub counts a skipped job as passed.

# holds <name> <line>: the workflow has the whole line, with its indentation, exactly once.
holds() {
  if [ "$(grep -Fxc -- "$2" "$workflow")" != 1 ]; then fail "$1: the workflow must hold once: $2"; fi
}

triggers="$(awk '/^[^ ]/ { inside = ($0 == "on:") } inside && NF && !/^ *#/' "$workflow")"
expected_triggers="on:
  push:
    branches: [main]
  pull_request:"
if [ "$triggers" != "$expected_triggers" ]; then
  fail "the workflow must start on every pull request and every push to main, got: $triggers"
fi
jobs="$(awk '/^[^ ]/ { inside = ($0 == "jobs:") } inside && /^  [^ #]/' "$workflow")"
if [ "$jobs" != "  dafny_values:" ]; then fail "the workflow must have the one job dafny_values, got: $jobs"; fi

holds "each push to main has a concurrency group of its own" \
  "  group: mutation-\${{ github.event_name == 'pull_request' && github.ref || github.run_id }}"
holds "a newer run cancels the older one of its group" "  cancel-in-progress: true"
holds "the checkout has the first parent" "          fetch-depth: 2"
holds "the conditions name the deciding step" "        id: decide"
holds "a failure of the decision is not lost" \
  "          needed=\"\$(tool/needs_mutation_test.sh 'HEAD^1' HEAD)\""
holds "the decision is the output of its step" "          echo \"needed=\$needed\" >>\"\$GITHUB_OUTPUT\""
if grep -q 'continue-on-error' "$workflow"; then fail "the workflow must not set continue-on-error"; fi

# Every step after the deciding one has the condition. The job and the steps before have none.
problems="$(awk -v condition="        if: steps.decide.outputs.needed == 'true'" '
  function end_step() { if (later && !has) print "no condition on the step that ends at line " last }
  /^      - / { end_step(); later = decided; has = 0 }
  NF && !/^ *#/ { last = NR }
  /^        id: decide$/ { decided = 1 }
  /^ *(- )?if:/ { if (later && $0 == condition) has = 1; else print "line " NR " has" $0 }
  END { end_step() }
' "$workflow")"
if [ -n "$problems" ]; then
  fail "in the workflow each step after the decision, and nothing else, must wait for it: $problems"
fi

if [ "$failures" -ne 0 ]; then exit 1; fi
echo "needs_mutation_test: every case passed"
