#!/usr/bin/env bash
# Verifies a Dafny file and emits Dart: tool/translate.sh <input.dfy> <output-stem> [dafny options]
# Writes <output-stem>.dart, formatted. A run that fails after it sets its exit trap removes that file, even an older one.
# A run that stops before that, for example on wrong arguments, leaves an older <output-stem>.dart as it was.
# A run killed with SIGKILL does not run the exit trap, so an older <output-stem>.dart can remain after it.
# A file that already holds the result is not written again, so a run that changes nothing leaves it untouched.
# Pass --no-verify to skip the proof (tests of the translator only). The Dart then says so.
set -euo pipefail
. "$(dirname "$0")/env.sh"
input="$1"; stem="$2"; shift 2
# The format of all generated Dart, golden cases included. It is stated here only.
language_version=3.14
page_width=80
# A project file could bring options of its own, --no-verify among them.
case "$input" in
  *.dfy) ;;
  *) echo "translate: the input must be one .dfy file, not '$input'" >&2; exit 2 ;;
esac
dart_file="$stem.dart"

work=""
finished=0
cleanup() {
  if [ -n "$work" ]; then rm -rf "$work"; fi
  if [ "$finished" -eq 0 ]; then rm -f "$dart_file"; fi
}
trap cleanup EXIT

# Dafny takes everything after the last dot of --output for an extension, so a stem such as
# decision_graph.g would lose its `.g`. It writes to a plain name in a scratch directory instead.
mkdir -p "$DAFNY_DART_ROOT/.tools/scratch"
work="$(mktemp -d "$DAFNY_DART_ROOT/.tools/scratch/translate.XXXXXX")"

# Without --verify-included-files, Dafny compiles an included file and never says it was not verified.
dafny build -t:dart "$input" --plugin "$DAFNY_DART_ROOT/translator/bin/DafnyDart.dll" \
  --verify-included-files --enforce-determinism --output "$work/library" "$@"

# Through stdin, so that no analysis_options.yaml near the output can change the format.
dart format --language-version="$language_version" --page-width="$page_width" <"$work/library.dart" >"$work/formatted.dart"
if ! cmp -s "$work/formatted.dart" "$dart_file"; then mv "$work/formatted.dart" "$dart_file"; fi
finished=1
