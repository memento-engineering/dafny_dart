#!/usr/bin/env bash
# Runs the pinned Dart in the directory it is called from: tool/dart.sh <arguments of dart>
# It works from any shell, where `. tool/env.sh` needs bash. Run tool/bootstrap.sh first.
set -euo pipefail
. "$(dirname "$0")/env.sh"
# By its path, so that a checkout without the toolchain fails and no other Dart runs.
exec "$DAFNY_DART_ROOT/.tools/dart-sdk/bin/dart" "$@"
