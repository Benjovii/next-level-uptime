#!/usr/bin/env bash
# Opens, updates or closes the one "site-down" issue, and posts to Slack when
# SLACK_WEBHOOK_URL is set (NLS-489). PROBLEM is empty when all is well.
# Needs GH_TOKEN and GH_REPO, which the workflow provides.
set -euo pipefail

LABEL=site-down
PROBLEM="${PROBLEM:-}"
NOW=$(date -u +"%Y-%m-%d %H:%M UTC")
TITLE="usenextlevel.app: $PROBLEM"

slack() {
  if [ -n "${SLACK_WEBHOOK_URL:-}" ]; then
    curl --silent --max-time 15 -X POST -H 'Content-type: application/json' \
      --data "$(jq -n --arg t "$1" '{text: $t}')" "$SLACK_WEBHOOK_URL" > /dev/null || echo "The Slack post did not go through."
  fi
}

open=$(gh issue list --label "$LABEL" --state open --limit 1 --json number,title,updatedAt)
num=$(printf '%s' "$open" | jq -r '.[0].number // empty')

if [ -n "$PROBLEM" ]; then
  if [ -z "$num" ]; then
    gh label create "$LABEL" --color B60205 --description "Opened and closed by the uptime check" > /dev/null 2>&1 || true
    gh issue create --label "$LABEL" --title "$TITLE" --body "@Benjovii the uptime check found a problem with https://usenextlevel.app: **$PROBLEM** (first seen $NOW).

Where to look:
- The health page: https://usenextlevel.app/api/health
- The jobs: https://usenextlevel.app/internal/jobs
- The releases, and roll back if a deploy caused it: https://usenextlevel.app/internal/deploys
- The deployment on Vercel

This issue closes itself when the check passes again. The check runs from GitHub every 5 minutes, and GitHub sometimes runs it late." > /dev/null
    slack "Next Level problem: $PROBLEM ($NOW). https://usenextlevel.app/internal/jobs"
    echo "opened: $PROBLEM"
  else
    was=$(printf '%s' "$open" | jq -r '.[0].title')
    updated=$(printf '%s' "$open" | jq -r '.[0].updatedAt')
    if [ "$was" != "$TITLE" ]; then
      gh issue edit "$num" --title "$TITLE" > /dev/null
      gh issue comment "$num" --body "Now: $PROBLEM ($NOW)." > /dev/null
      slack "Next Level, the problem changed: $PROBLEM ($NOW)."
      echo "changed: $PROBLEM"
    elif [ $(( $(date -u +%s) - $(date -u -d "$updated" +%s) )) -ge 86400 ]; then
      gh issue comment "$num" --body "Still: $PROBLEM ($NOW)." > /dev/null
      slack "Next Level, still a problem a day on: $PROBLEM."
      echo "reminded: $PROBLEM"
    else
      echo "still open: $PROBLEM"
    fi
  fi
else
  if [ -n "$num" ]; then
    gh issue close "$num" --comment "Back to normal at $NOW." > /dev/null
    slack "Next Level is back to normal ($NOW)."
    echo "closed: back to normal"
  else
    echo "all well"
  fi
fi
