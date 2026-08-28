# Playbook: incident remediation

Run this only after a human has accepted a root cause write-up. Attach the triage
session or its write-up to the request.

## Procedure

1. Restate the accepted root cause in one sentence, and the fix you are about to
   make. If they do not match the accepted diagnosis, stop.
2. Branch from the branch that is deployed, not from `main`, unless told otherwise.
3. Write the failing test first. It must fail on the current code for the reason in
   the diagnosis, not for an unrelated reason. Show that failure.
4. Make the smallest change that fixes the cause. Validate at the boundary the
   input crosses, and leave existing domain-level guards in place.
5. Fix the quiet defect found during triage in the same pull request only if it is
   on the same code path. Otherwise raise it separately and link it.
6. Follow `@skills:local-testing`: `uv run ruff check .`, `uv run ruff format
   --check .`, `uv run pytest -q`, then the endpoint smoke test.
7. Confirm the numbers callers already depend on did not move: a valid `window`
   must return the same anomaly count as before the change.
8. Open a pull request. In the body: the incident link, the root cause, the change,
   the test evidence with the commands and their output, what you deliberately did
   not change, and the rollback.

## Approval gates

- Do not merge. A human reviewer merges.
- Do not touch `config.py` defaults without saying so in the pull request title.
- Do not change sample data (`AGENTS.md`).
- If the fix turns out to need more than about 50 changed lines, post the plan and
  wait rather than continuing.

## Postmortem

When the incident is resolved, draft the postmortem from the paging record and the
triage write-up: timeline in UTC, impact, root cause, contributing factors,
detection gap, what fixed it, and follow-up actions with an owner suggested for
each. Mark it a draft for the incident commander to edit. Contributing factors and
the detection gap are the parts humans skip, so write them properly.
