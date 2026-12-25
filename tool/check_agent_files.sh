#!/usr/bin/env bash
# Checks that AGENTS.md is the one instruction file for agents, and light: tool/check_agent_files.sh
# Fails when CLAUDE.md or .claude/CLAUDE.md exists, and when AGENTS.md is missing or longer than 80 lines.
# Names every problem and what to do about it, and then fails. Needs only bash and awk.
set -euo pipefail
if [ "$#" -ne 0 ]; then echo "usage: tool/check_agent_files.sh" >&2; exit 64; fi
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

limit=80
failures=0
fail() {
  echo "check_agent_files: $1" >&2
  failures=$((failures + 1))
}

for file in CLAUDE.md .claude/CLAUDE.md; do
  # -e is false for a broken link, which is still a file to delete.
  if [ -e "$file" ] || [ -L "$file" ]; then
    fail "$file exists. Move what an agent must know before it starts to AGENTS.md, and delete $file."
  fi
done

if [ ! -f AGENTS.md ]; then
  fail "AGENTS.md is missing. Write it at the root of the repository, with its layout, commands and rules."
else
  # Not wc -l, which does not count a last line without a newline.
  lines="$(awk 'END { print NR }' AGENTS.md)"
  if [ "$lines" -gt "$limit" ]; then
    fail "AGENTS.md has $lines lines, and at most $limit are allowed. Move detail to docs/ and link it."
  fi
fi

if [ "$failures" -ne 0 ]; then exit 1; fi
echo "check_agent_files: AGENTS.md is the one instruction file, and light"
