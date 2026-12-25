#!/usr/bin/env bash
# Checks tool/dart.sh: tool/check_dart.sh
# It must run the pinned Dart in the directory it is called from, hand over its arguments and exit code, and
# fail in a checkout without the toolchain, where no other Dart may run. Needs a bootstrapped checkout.
set -euo pipefail
. "$(dirname "$0")/env.sh"
root="$DAFNY_DART_ROOT"

mkdir -p "$root/.tools/scratch"
work="$(mktemp -d "$root/.tools/scratch/check_dart.XXXXXX")"
trap 'rm -rf "$work"' EXIT
work="$(cd "$work" && pwd -P)"
fail() { echo "check_dart: $1" >&2; exit 1; }

# Another Dart, first on PATH in every run below.
mkdir "$work/other" "$work/caller"
printf '#!/bin/sh\necho "another Dart ran"\n' >"$work/other/dart"
chmod +x "$work/other/dart"

printf '%s\n' "import 'dart:io';" \
  'void main(List<String> arguments) {' \
  '  print(File(Platform.resolvedExecutable).parent.resolveSymbolicLinksSync());' \
  '  print(Directory.current.resolveSymbolicLinksSync());' \
  "  print(arguments.join('|'));" \
  '  exitCode = 42;' \
  '}' >"$work/caller/probe.dart"
expected="$(cd "$root/.tools/dart-sdk/bin" && pwd -P)
$work/caller
a b|c"
status=0
actual="$(cd "$work/caller" && PATH="$work/other:$PATH" "$root/tool/dart.sh" probe.dart 'a b' c)" || status=$?
[ "$actual" = "$expected" ] || fail "expected this output:
$expected
and got this:
$actual"
[ "$status" -eq 42 ] || fail "the exit code was $status and not Dart's own, 42"

# The same script in a checkout that was not bootstrapped.
mkdir -p "$work/bare/tool"
cp "$root/tool/dart.sh" "$root/tool/env.sh" "$work/bare/tool/"
status=0
actual="$(PATH="$work/other:$PATH" "$work/bare/tool/dart.sh" --version 2>&1)" || status=$?
[ "$status" -ne 0 ] || fail "it succeeded without the toolchain: $actual"
case "$actual" in
  *"$work/bare/.tools/dart-sdk/bin/dart"*) ;;
  *) fail "without the toolchain it did not name the missing Dart: $actual" ;;
esac

echo "check_dart: tool/dart.sh runs the pinned Dart"
