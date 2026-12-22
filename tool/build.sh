#!/usr/bin/env bash
# Builds the translator plugin to translator/bin/DafnyDart.dll.
set -euo pipefail
. "$(dirname "$0")/env.sh"
dotnet build "$DAFNY_DART_ROOT/translator/DafnyDart.csproj" -c Release -v quiet --nologo \
  -p:DafnyDir="$DAFNY_DART_ROOT/.tools/dafny" -o "$DAFNY_DART_ROOT/translator/bin" "$@"
