#!/usr/bin/env bash
# usage: ci_step.sh <name> <command...>
# Runs the command, tees output to ci-logs/<name>.log, emits `::error::` annotations for `error:` lines, keeps the exit code.
name="$1"; shift
mkdir -p ci-logs
set -o pipefail
"$@" 2>&1 | tee "ci-logs/$name.log"
rc=${PIPESTATUS[0]}
grep -E 'error:' "ci-logs/$name.log" | sed -E "s#${GITHUB_WORKSPACE:-/nonexistent}/##g" | awk '!seen[$0]++' | head -40 \
  | while IFS= read -r l; do echo "::error::[$name] ${l:0:400}"; done
exit "$rc"
