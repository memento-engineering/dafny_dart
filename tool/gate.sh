#!/usr/bin/env bash
# Runs every check CI runs, and CI calls it: tool/gate.sh
# Sets up the toolchain, then runs the test of the decision whether to run the mutation test, the check of
# tool/dart.sh, the check of the instruction file for agents with its test, the golden cases and behaviour
# tests, the regeneration check, and the checks of each Dart package. Stops at the first of these that
# fails. Needs node on PATH.
# The mutation test is not in it: that has a workflow of its own.
set -euo pipefail
if [ "$#" -ne 0 ]; then echo "usage: tool/gate.sh" >&2; exit 64; fi
# Required and not skipped: CI runs the tests as JavaScript, so a gate without them would pass where CI fails.
if ! command -v node >/dev/null; then
  echo "gate: node is not on PATH, and the tests must also run as JavaScript" >&2
  exit 1
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

echo "== bootstrap the toolchain =="
tool/bootstrap.sh
. "$root/tool/env.sh"

echo "== the decision whether to run the mutation test =="
tool/needs_mutation_test_test.sh

echo "== tool/dart.sh runs the pinned Dart =="
tool/check_dart.sh

echo "== AGENTS.md is the one instruction file =="
tool/check_agent_files_test.sh
tool/check_agent_files.sh

echo "== golden cases and behaviour tests =="
tool/test.sh

echo "== the generated Dart is current =="
tool/check_generated.sh

echo "== analyze, format and test the packages =="
failed=()
for pubspec in packages/dafny_values/pubspec.yaml examples/*/pubspec.yaml; do
  package="$(dirname "$pubspec")"
  echo "== $package =="
  (
    cd "$package" || exit 1
    status=0
    dart pub get || exit 1
    dart analyze --fatal-infos || status=1
    # Generated files are left out: regeneration above already pins their form.
    git ls-files -z -- '*.dart' ':!*.g.dart' |
      xargs -0 dart format --output=none --set-exit-if-changed || status=1
    dart test || status=1
    # Exit code 79 is "no tests ran": every test of the package is for the VM only.
    node_status=0
    dart test -p node || node_status=$?
    if [ "$node_status" -ne 0 ] && [ "$node_status" -ne 79 ]; then status=1; fi
    exit "$status"
  ) || failed+=("$package")
done
if [ "${#failed[@]}" -ne 0 ]; then
  echo "failed: ${failed[*]}"
  exit 1
fi
