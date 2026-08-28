# Playbook: incident triage and root cause analysis

Register this in the web app under Playbooks, then attach it to the automation that
runs on the alert webhook. Diagnosis only. No code changes in this playbook.

## Procedure

1. Read the alert payload. Record the service, environment, endpoint, first seen
   time, observed rate and the callers listed as affected.
2. Open the runbook for the endpoint under `incident-demo/runbooks/` and follow its
   triage steps. If no runbook exists, say so in the write-up.
3. Read the logs and the trace summary linked from the alert. Separate the requests
   that fail from the requests that succeed, and state what distinguishes them.
4. Read the code path in the traceback, starting at the first frame inside the
   service package. Name the exact file and line where the failure originates.
5. Identify the culprit change with `git log` and `git diff` on the deployed branch.
   Quote the specific lines the change removed or altered. If the change only
   exposed an existing weakness, say that instead of blaming the commit.
6. Look for a second defect on the same code path that does not page: a request
   that returns 200 with the wrong answer is worse than one that fails loudly.
7. Check the repository conventions in `AGENTS.md` and note which of them the
   change violated.
8. Do not modify code, do not push, do not open a pull request in this session.

## Output

Post one write-up, in this order, in the incident thread or the ticket:

- Impact, in one sentence: what broke, for whom, since when.
- Evidence: the failing versus succeeding requests, and the log or span lines that
  show it.
- Root cause: the file, the line, and the reason.
- Culprit change: commit, author, date, and the lines that matter.
- Second-order finding: the quiet defect, or "none found" explicitly.
- Containment available now, without a deploy.
- Proposed fix, with the test that would prove it, and the risk of the fix.
- Confidence, and what would change your mind.

Keep it short enough that an on-call engineer reads all of it. Bullets, not prose.

## Stop and ask

Stop and ask a human before continuing if any of the following is true:

- The evidence supports more than one root cause and you cannot distinguish them
  from the data available.
- The fix would need a change to a public API contract or to a stored data format.
- The alert points at a service or repository you were not given access to.
