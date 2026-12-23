#!/bin/bash
# Re-runs a workflow run until a Mac picks it up and one image passes.
R="repos/$GITHUB_REPOSITORY/actions"

catch() {     # $1 = run id; 0 = one image passed, 1 = a job really ran and failed
  local id=$1 st jobs last=""
  while true; do
    st=$(gh api "$R/runs/$id" --jq .status) || { sleep 60; continue; }
    jobs=$(gh api "$R/runs/$id/jobs" --jq '.jobs[]|"\(.name)|\(.status)|\(.conclusion)|\(.runner_name // "")"') || { sleep 60; continue; }
    [ "$jobs" != "$last" ] && { date -u +%T; echo "$jobs"; last=$jobs; }
    if grep -q '|completed|success|' <<<"$jobs"; then
      [ "$st" = completed ] || gh api -X POST "$R/runs/$id/cancel" >/dev/null
      return 0
    fi
    if grep -qE '\|completed\|(failure|timed_out)\|.+' <<<"$jobs"; then
      [ "$st" = completed ] || gh api -X POST "$R/runs/$id/cancel" >/dev/null
      return 1
    fi
    if [ "$st" = completed ]; then
      echo "$(date -u +%T) no Mac was free, asking again"
      gh api -X POST "$R/runs/$id/rerun-failed-jobs" >/dev/null || echo "re-run refused"
      sleep 30
    fi
    sleep 30
  done
}

catch "$RUN"
