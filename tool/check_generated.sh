#!/usr/bin/env bash
# Checks that the committed generated Dart is current: tool/check_generated.sh
# Runs tool/generate.sh and fails when that changes a file, tracked or untracked, that git does not ignore.
# It compares with the working tree and not with the last commit, so uncommitted work passes when its
# generated files are current. A stale file is left regenerated. Needs a bootstrapped checkout.
set -euo pipefail
. "$(dirname "$0")/env.sh"
cd "$DAFNY_DART_ROOT"

mkdir -p .tools/scratch
work="$(mktemp -d "$DAFNY_DART_ROOT/.tools/scratch/check_generated.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# A snapshot is a tree, made with an index and an object directory of its own, so that the repository's
# are only read. The index starts as a copy: an empty one would miss a tracked file that is also ignored.
objects="$(cd "$(git rev-parse --git-path objects)" && pwd)"
mkdir "$work/objects"
cp -p "$(git rev-parse --git-path index)" "$work/index"
scratch_git() {
  GIT_INDEX_FILE="$work/index" GIT_OBJECT_DIRECTORY="$work/objects" \
    GIT_ALTERNATE_OBJECT_DIRECTORIES="$objects" git "$@"
}
snapshot() { scratch_git add -A && scratch_git write-tree; }

before="$(snapshot)"
tool/generate.sh
after="$(snapshot)"

if [ "$before" != "$after" ]; then
  scratch_git diff-tree -r -p "$before" "$after"
  echo "check_generated: regeneration changed these files. They are now regenerated: commit them."
  scratch_git -c core.quotePath=false diff-tree -r --name-only "$before" "$after"
  exit 1
fi
echo "check_generated: the generated Dart is current"
