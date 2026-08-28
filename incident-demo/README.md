# Incident response demo track

A self-contained scenario for demonstrating automated incident response, triage,
root cause analysis and remediation on top of this repository. English, so it can
be run alongside the Japanese harness demo in `docs/demo-script-ja.md` or on its own.

The story the audience sees:

1. An alert fires on the `sensor-analytics` service: HTTP 500 rate on `/anomalies`.
2. The alert, not a person, starts Devin.
3. Devin reads the alert payload, the logs, the trace summary and the runbook,
   finds the culprit commit and posts a root cause write-up.
4. On approval, Devin fixes the endpoint, adds a regression test and opens a PR.
5. Devin drafts the postmortem from the same session.

Everything in this directory is synthetic. No customer data, no production access.

## What is here

| File | Role in the demo |
|---|---|
| `scripts/seed_incident.sh` | Creates the broken branch that the incident is about, with a plausible culprit commit |
| `scripts/fire_alert.py` | Sends the alert payload to a Devin automation webhook, or prints the exact prompt for a manual session |
| `alerts/datadog-monitor-500-spike.json` | The alert payload, Datadog monitor shape |
| `alerts/sentry-issue.json` | The same failure as a Sentry issue, with the stack trace |
| `alerts/pagerduty-incident.json` | The paging record, used for the postmortem step |
| `observability/app-logs.txt` | Application logs covering the incident window, including the traceback |
| `observability/trace-summary.md` | Span breakdown for one failing request |
| `runbooks/anomalies-endpoint.md` | The runbook Devin is expected to follow |
| `playbooks/incident-triage-rca.md` | Playbook for the triage and RCA step |
| `playbooks/incident-remediation.md` | Playbook for the fix step, with the approval gate |

The demo script with timings and talk track is `docs/demo-script-incident-response.md`.

## The seeded defect

`GET /anomalies` takes a `window` query parameter. On `main` it is validated at the
API boundary (`window >= 2`), so a bad value returns 422 and `find_anomalies`
rejects `window=0` instead of silently substituting the default.

`scripts/seed_incident.sh` removes that validation on a demo branch, as a commit
that looks like an ordinary feature change: "make the anomaly window caller
configurable". Two defects come back with it:

- `GET /anomalies?window=1` raises `ValueError` inside `rolling_baseline`, which
  FastAPI turns into a 500. This is the loud one, and it is what pages.
- `GET /anomalies?window=0` returns 200 with `window: 12`, because `window or
  default` treats 0 as absent. This is the quiet one, and it is the more
  interesting finding: wrong numbers, no alert.

Both are real, both are findable from the logs plus the code, and the fix is
verifiable by `uv run pytest`.

## Before the meeting

```bash
# 1. Broken branch pushed, so the incident has a culprit commit
./incident-demo/scripts/seed_incident.sh --push

# 2. Check what will be sent, without sending anything
uv run python incident-demo/scripts/fire_alert.py --dry-run

# 3. Optional: a Devin automation on the incoming webhook trigger,
#    attached to the triage playbook, then
export DEVIN_WEBHOOK_URL="https://.../hooks/<id>"
uv run python incident-demo/scripts/fire_alert.py
```

Run a full rehearsal once, keep the resulting session URL, and use it as the
fallback if the live run is slow or the room's network is unreliable.

## Cleaning up

Substitute the branch name the seed script printed for `demo/incident-<stamp>`,
and skip the second line if you never pushed it.

```bash
git branch -D demo/incident-<stamp>
git push origin --delete demo/incident-<stamp>
```
