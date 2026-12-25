#!/usr/bin/env bash
# Builds the translator and runs its golden cases: tool/test.sh [name-filter]
# The filter is a substring of the case name. A case passes as docs/subset.md, "Golden cases", says.
# Then analyzes and tests the cases as a Dart package. Exits non-zero if anything fails.
set -uo pipefail
. "$(dirname "$0")/env.sh"
root="$DAFNY_DART_ROOT"
cases="$root/translator/test/cases"
work="$root/.tools/scratch/golden"

# Translates one case into $work/<name>/ and says in $work/<name>/result why it fails, if it does.
# The words of the case's translate.options, when it has one, go to tool/translate.sh after the stem.
run_case() {
  local name="$1" dir="$cases/$1" out="$work/$1" status=0 line error options=()
  rm -rf "$out" && mkdir -p "$out"
  if [ -f "$dir/translate.options" ]; then read -r -a options <"$dir/translate.options"; fi
  # The bash 3.2 of macOS takes an empty array for an unset variable, so it is expanded only with elements.
  "$root/tool/translate.sh" "$dir/input.dfy" "$out/output" ${options[@]+"${options[@]}"} >"$out/log" 2>&1 || status=$?
  {
    if [ -f "$dir/expected.dart" ]; then
      if [ "$status" -ne 0 ]; then
        echo "translation failed with exit code $status:"; cat "$out/log"
      elif [ ! -f "$out/output.dart" ]; then
        echo "translation wrote no Dart file:"; cat "$out/log"
      else
        diff -u --label expected.dart --label output.dart "$dir/expected.dart" "$out/output.dart"
      fi
    elif [ -f "$dir/expected.refusal" ]; then
      if [ "$status" -eq 0 ]; then echo "the input was not refused"; fi
      if [ -n "$(find "$out" -name '*.dart*')" ]; then echo "a Dart file was written"; fi
      while IFS= read -r line || [ -n "$line" ]; do
        if [ -n "$line" ] && ! grep -qF -- "$line" "$out/log"; then echo "missing from the output: $line"; fi
      done <"$dir/expected.refusal"
      # Refused for the stated reason only: every refusal is one the case expects.
      grep -F 'Dart backend:' "$dir/expected.refusal" >"$out/reasons"
      while IFS= read -r error; do echo "unexpected refusal: $error"; done \
        < <(grep -F 'Dart backend:' "$out/log" | grep -vFf "$out/reasons")
    else
      echo "the case has neither expected.dart nor expected.refusal"
    fi
  } >"$out/result"
  if [ -s "$out/result" ] && [ -f "$dir/expected.refusal" ]; then
    { echo "output:"; cat "$out/log"; } >>"$out/result"
  fi
}

if [ "${1:-}" = --run-case ]; then run_case "$2"; exit; fi

filter="${1:-}"
"$root/tool/build.sh" || exit 1

names=()
for dir in "$cases"/*/; do
  name="$(basename "$dir")"
  case "$name" in *"$filter"*) names+=("$name") ;; esac
done
if [ "${#names[@]}" -eq 0 ]; then echo "test: no case matches '$filter'" >&2; exit 1; fi

mkdir -p "$work"
printf '%s\n' "${names[@]}" | xargs -P 4 -n 1 "$root/tool/test.sh" --run-case

failed=0
for name in "${names[@]}"; do
  if [ -f "$work/$name/result" ] && [ ! -s "$work/$name/result" ]; then
    echo "pass $name"
  else
    failed=$((failed + 1))
    echo "FAIL $name"
    sed 's/^/    /' "$work/$name/result"
  fi
done
echo "golden cases: $((${#names[@]} - failed)) passed, $failed failed"

# What a golden case cannot show: how the options of a run change what is refused and written.
# Runs a command that must fail, say something and write no Dart: expect_failure <name> <text> <command...>
expect_failure() {
  local name="$1" text="$2" out="$work/$1"; shift 2
  rm -rf "$out" && mkdir -p "$out"
  if "$@" >"$out/log" 2>&1; then echo "FAIL $name: it succeeded"
  elif ! grep -qF -- "$text" "$out/log"; then echo "FAIL $name: missing from the output: $text"; cat "$out/log"
  elif [ -n "$(find "$out" -name '*.dart*')" ]; then echo "FAIL $name: a Dart file was written"
  else echo "pass $name"; return 0
  fi
  failed=$((failed + 1))
}

if [ -z "$filter" ]; then
  unproved="$work/includes_unproved.dfy"
  printf 'include "%s"\nmodule Uses { import Unproved function Head(s: seq<string>): string { Unproved.First(s) } }\n' \
    "$root/translator/test/shared/unproved.dfy" >"$unproved"
  expect_failure include_is_verified "index out of range" \
    "$root/tool/translate.sh" "$unproved" "$work/include_is_verified/output"
  expect_failure include_needs_the_option "Dart backend: unsupported build: 'unproved.dfy'" \
    dafny build -t:dart "$unproved" --plugin "$root/translator/bin/DafnyDart.dll" \
    --output "$work/include_needs_the_option/output"

  # A warning can mean a hole in the proof. By default it stops Dafny, in an included file too.
  bodyless="$root/translator/test/shared/bodyless.dfy"
  bodyless_included="$work/includes_bodyless.dfy"
  printf 'include "%s"\nmodule Uses { import Bodyless function Head(s: seq<string>): string { Bodyless.First(s) } }\n' \
    "$bodyless" >"$bodyless_included"
  expect_failure warning_stops_the_build "warnings were found" \
    "$root/tool/translate.sh" "$bodyless" "$work/warning_stops_the_build/output"
  expect_failure warning_in_an_include "this loop has no body" \
    "$root/tool/translate.sh" "$bodyless_included" "$work/warning_in_an_include/output"
  expect_failure warnings_cannot_be_allowed "Dart backend: unsupported build: some of Dafny's warnings" \
    "$root/tool/translate.sh" "$bodyless" "$work/warnings_cannot_be_allowed/output" --allow-warnings
  project="$work/project/dfyconfig.toml"
  mkdir -p "$work/project"
  printf 'includes = ["%s"]\n[options]\nno-verify = true\n' "$root/translator/test/shared/unproved.dfy" >"$project"
  expect_failure project_file_is_no_input "the input must be one .dfy file" \
    "$root/tool/translate.sh" "$project" "$work/project_file_is_no_input/output"

  # A misspelled argument of the plugin would otherwise give another library without a word.
  expect_failure unknown_plugin_argument "Dart backend: unknown plugin argument 'no-such-argument'" \
    dafny build -t:dart "$cases/strings_empty/input.dfy" \
    --plugin "$root/translator/bin/DafnyDart.dll,no-such-argument" \
    --output "$work/unknown_plugin_argument/output"

  # Dart without a proof says so in its header.
  if "$root/tool/translate.sh" "$root/translator/test/shared/unproved.dfy" "$work/unverified" --no-verify \
      >"$work/unverified.log" 2>&1 && grep -qx '// NOT VERIFIED: the proof was skipped with --no-verify' "$work/unverified.dart"; then
    echo "pass unverified_dart_says_so"
  else
    echo "FAIL unverified_dart_says_so"; cat "$work/unverified.log"
    failed=$((failed + 1))
  fi

  # --code-points is no option of Dafny, so it works on either side of one. The header shows both, the
  # strings right after the version of Dafny and the missing proof after them.
  any_place="$work/code_points_any_place"
  rm -rf "$any_place" && mkdir -p "$any_place"
  any_place_header=$'// Strings: code points\n// NOT VERIFIED: the proof was skipped with --no-verify\n//'
  if "$root/tool/translate.sh" "$root/translator/test/shared/unproved.dfy" "$any_place/before" --code-points --no-verify \
      >"$any_place/log" 2>&1 \
    && "$root/tool/translate.sh" "$root/translator/test/shared/unproved.dfy" "$any_place/after" --no-verify --code-points \
      >>"$any_place/log" 2>&1 \
    && cmp "$any_place/before.dart" "$any_place/after.dart" >>"$any_place/log" 2>&1 \
    && [ "$(grep -A 3 '^// Dafny: ' "$any_place/before.dart" | tail -n +2)" = "$any_place_header" ]; then
    echo "pass code_points_any_place"
  else
    echo "FAIL code_points_any_place"; cat "$any_place/log"; head -n 9 "$any_place/before.dart"
    failed=$((failed + 1))
  fi
fi

status=0
[ "$failed" -eq 0 ] || status=1
cd "$root/translator/test" || exit 1
dart pub get >/dev/null || status=1
dart analyze --fatal-infos || status=1
dart test --reporter=failures-only || status=1
# Integers differ on JavaScript, so the behaviour tests run there too.
if command -v node >/dev/null; then
  dart test --platform node --reporter=failures-only || status=1
else
  echo "test: node is not on PATH, and the tests must also run as JavaScript" >&2
  status=1
fi
exit "$status"
