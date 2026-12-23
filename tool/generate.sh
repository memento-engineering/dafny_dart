#!/usr/bin/env bash
# Regenerates every committed generated file: tool/generate.sh
# CI runs it and then `git diff --exit-code`. Each spec is verified first, and a failure stops the run.
set -euo pipefail
. "$(dirname "$0")/env.sh"
root="$DAFNY_DART_ROOT"

"$root/tool/build.sh"

# One call for each generated file: the spec, then the Dart file without its `.dart`.
"$root/tool/translate.sh" \
  "$root/examples/decisions_graph/spec/DecisionGraph.dfy" \
  "$root/examples/decisions_graph/lib/src/decision_graph.g"
"$root/tool/translate.sh" \
  "$root/examples/histories/spec/histories.dfy" \
  "$root/examples/histories/lib/src/histories.g"

# Dart that was made without a proof says so, and none of it may be committed.
unverified="$(grep -rlF --include='*.dart' '// NOT VERIFIED' "$root/examples" "$root/packages" || true)"
if [ -n "$unverified" ]; then echo "generate: not verified: $unverified" >&2; exit 1; fi
