#!/bin/bash
# Re-runs workflow runs until a Mac picks each up and one image passes.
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

pids=""; bad=0
for r in $RUNS; do catch "$r" & pids="$pids $!"; done
for p in $pids; do wait "$p" || bad=1; done
exit $bad
