#!/usr/bin/env bash
# Is usenextlevel.app up, and are its scheduled jobs running? (NLS-489)
# Prints nothing when all is well, otherwise one line saying what is wrong.
# Reads the site's public health page, the same one any visitor can open.
set -uo pipefail

URL="${HEALTH_URL:-https://usenextlevel.app/api/health}"
TRIES="${TRIES:-3}"
GAP="${GAP:-20}"

problem=""
for i in $(seq 1 "$TRIES"); do
  body=$(curl --silent --max-time 20 --write-out $'\n%{http_code}' "$URL" 2>/dev/null) || true
  code="${body##*$'\n'}"
  json="${body%$'\n'*}"
  [ -z "$code" ] && code=000
  status=$(printf '%s' "$json" | jq -r '.status // empty' 2>/dev/null || true)

  if [ "$code" = 200 ] && [ "$status" = ok ]; then
    # The site works. Are its jobs still running? (Missing on older releases: fine.)
    scheduler=$(printf '%s' "$json" | jq -r '.scheduler // "unknown"' 2>/dev/null || echo unknown)
    if [ "$scheduler" = late ]; then
      problem="its scheduled jobs have not run for over 20 minutes"
    else
      problem=""
    fi
    break
  fi

  if [ "$code" = 000 ]; then
    problem="the site is not answering"
  elif [ "$status" = degraded ]; then
    down=$(printf '%s' "$json" | jq -r '[(.checks // {}) | to_entries[] | select(.value != "ok") | .key] | join(" and ")' 2>/dev/null || true)
    verb=is; case "$down" in *" and "*) verb=are;; esac
    problem="the site is up but its ${down:-health check} $verb down"
  else
    problem="the site answered with an error (HTTP $code)"
  fi
  # A blip is not an outage: try again before saying so.
  if [ "$i" -lt "$TRIES" ]; then sleep "$GAP"; fi
done

printf '%s' "$problem"
