# Next Level uptime check

Watches [usenextlevel.app](https://usenextlevel.app) from outside its own host.
It's the one check that still works when the site, or its scheduled jobs,
have stopped. The app's own alerts can't send anything then.

Every 5 minutes, GitHub runs `check.sh` against the site's public health page,
`https://usenextlevel.app/api/health`. It reports a problem when:

- the site doesn't answer, or answers with an error,
- the site answers but part of it (the database, the secrets) is down, or
- the site works but its scheduled jobs haven't run for over 20 minutes.

A blip isn't an outage: a failed check is tried three times, 20 seconds
apart, before it counts.

**When there's a problem**, `alert.sh` opens one issue labelled
`site-down`. You get GitHub's email, and a push if the GitHub app is on
your phone. The issue is updated if the problem changes, reminded once a day
if it lasts, and closed by the first good check. If the repository secret
`SLACK_WEBHOOK_URL` is set, every change is posted to Slack as well.

**To test it:** Actions, Uptime, Run workflow, tick "Open a test alert". The
next normal check closes the test issue.

GitHub sometimes runs scheduled checks late, so expect to hear within about
5 to 20 minutes. Part of NLS-481 and NLS-488 in Next Level; the app's side is
in `docs/infra/OPS.md` of the app's repository.
