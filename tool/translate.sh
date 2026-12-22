#!/usr/bin/env bash
# Verifies a Dafny file and emits Dart: tool/translate.sh <input.dfy> <output-stem> [dafny options]
# Writes <output-stem>.dart. Pass --no-verify to skip the proof (tests of the translator only).
set -euo pipefail
. "$(dirname "$0")/env.sh"
input="$1"; stem="$2"; shift 2
dafny build -t:dart "$input" --plugin "$DAFNY_DART_ROOT/translator/bin/DafnyDart.dll" \
  --enforce-determinism --output "$stem" "$@"
