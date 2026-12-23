#!/usr/bin/env bash
# Regenerates every committed generated file: tool/generate.sh
# CI runs it and then `git diff --exit-code`. Each spec is verified first, and a failure stops the run.
set -euo pipefail
. "$(dirname "$0")/env.sh"
root="$DAFNY_DART_ROOT"

"$root/tool/build.sh"

# One line for each generated file: the spec, then the Dart file without its `.dart`.
specs=""
outputs=""
translate() {
  "$root/tool/translate.sh" "$root/$1" "$root/$2"
  specs+="$1"$'\n'
  outputs+="$2.dart"$'\n'
}
translate examples/decisions_graph/spec/DecisionGraph.dfy examples/decisions_graph/lib/src/decision_graph.g
translate examples/histories/spec/histories.dfy examples/histories/lib/src/histories.g

# The list above is written by hand, so hold it against what the repository has.
missed=0
# A committed generated file that no line above writes would go stale unseen.
committed="$(git -C "$root" ls-files -- 'examples/*.g.dart' 'packages/*.g.dart')"
while IFS= read -r file; do
  if [ -n "$file" ] && [ -e "$root/$file" ] && ! grep -qxF -- "$file" <<<"$outputs"; then
    echo "generate: committed but not written by this run: $file" >&2
    missed=1
  fi
done <<<"$committed"
# A spec that no line above names is never verified here.
for spec in "$root"/examples/*/spec/*.dfy; do
  file="${spec#"$root/"}"
  if ! grep -qxF -- "$file" <<<"$specs"; then
    echo "generate: spec not translated: $file" >&2
    missed=1
  fi
done
[ "$missed" -eq 0 ] || exit 1

# Dart that was made without a proof says so, and none of it may be committed.
unverified="$(grep -rlF --include='*.dart' '// NOT VERIFIED' "$root/examples" "$root/packages" || true)"
if [ -n "$unverified" ]; then echo "generate: not verified: $unverified" >&2; exit 1; fi
