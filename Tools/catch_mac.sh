#!/bin/bash
# Re-runs a workflow run until a Mac picks it up and one image passes; then does the same for the screenshots.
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

catch "$BUILD_RUN" || { echo "The build ran and failed: run $BUILD_RUN"; exit 1; }
echo "Build passed. Starting the screenshots."
since=$(date -u +%Y-%m-%dT%H:%M:%SZ)
gh api -X POST "$R/workflows/screenshots.yml/dispatches" -f ref="$REF" || exit 1
shots=""
for _ in $(seq 1 20); do
  sleep 10
  shots=$(gh api "$R/workflows/screenshots.yml/runs?branch=$REF&event=workflow_dispatch&created=>=$since" --jq '.workflow_runs[0].id // empty')
  [ -n "$shots" ] && break
done
[ -n "$shots" ] || { echo "The screenshots run did not appear"; exit 1; }
echo "Screenshots run: $shots"
catch "$shots"
