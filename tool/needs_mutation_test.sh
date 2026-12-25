#!/usr/bin/env bash
# Decides whether a change can move the mutation score: tool/needs_mutation_test.sh <base> <head>
# Prints true when the two commits differ in the runtime library, its tests or the check itself, and false
# otherwise. Compares commits of the repository in the current directory. A move counts as a change of
# both paths. On a failure it prints nothing on standard output and exits non-zero.
set -euo pipefail
if [ "$#" -ne 2 ]; then echo "usage: tool/needs_mutation_test.sh <base> <head>" >&2; exit 64; fi

decide() {
  # --no-renames lists a moved file under its old path too. -z keeps git from quoting a path.
  git diff --no-renames --name-only -z "$1" "$2" -- | {
    needed=false
    # Reads the whole list: stopping early could end git diff with a broken pipe, which is a failure.
    while IFS= read -r -d '' path; do
      case "$path" in
        packages/dafny_values/* | tool/bootstrap.sh | tool/needs_mutation_test.sh | .github/workflows/mutation.yaml)
          needed=true ;;
      esac
    done
    echo "$needed"
  }
}

# Printed only after git has succeeded: pipefail makes a failure of git diff the failure of decide.
needed="$(decide "$1" "$2")"
echo "$needed"
