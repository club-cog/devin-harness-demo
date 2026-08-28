# Runbook: sensor-analytics 5xx on /anomalies

Owner: platform on-call. Severity guide: P2 while the 5xx rate is above 2 percent
of requests on the endpoint for 5 minutes.

## What the endpoint does

`GET /anomalies?device_id=<id>&column=<signal>&window=<n>` flags samples that
deviate from a rolling baseline. `window` is the number of samples in the rolling
window. Callers today are `fleet-dashboard` and `maintenance-scheduler`.

## Triage steps

1. Confirm the blast radius: which `device_id`, `column` and `window` values fail,
   and which succeed. A failure limited to one parameter value is a validation
   problem, not an outage.
2. Correlate with deploys. Compare `first_seen` on the alert against the deploy
   timeline, and against caller version changes. Both sides can move.
3. Read the traceback down to the first frame inside `sensor_analytics`. Framework
   frames above it are noise.
4. Check whether any request path returns 200 with the wrong result. Alerting only
   sees the 5xx, so silent wrong answers have to be found by reading, not paging.
5. Write the diagnosis into the incident before changing anything.

## Contain

Ask the calling service to stop sending the offending parameter value, or block it
at the gateway. Do not roll back a deploy that only exposed an input the service
should have rejected in the first place, unless the error budget forces it.

## Remediate

Validate at the API boundary, keep the domain-level guard in place, and add a
regression test that pins the response code for the bad input. Parameters and
thresholds belong in `config.py`, not in the handler.

## Verify

```bash
uv sync --extra dev
uv run ruff check .
uv run pytest -q
```

Then smoke-test the endpoint with the value from the alert and confirm it returns a
4xx, not a 5xx, and that a valid window still returns the same numbers as before.

## Close out

The postmortem needs the timeline, the root cause, the contributing factors, the
fix and the follow-up actions. Contributing factors matter more than the one-line
cause: a missing boundary check and a silent default are two separate lessons.
