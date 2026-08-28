# Demo script: automated incident response, triage and remediation (12 to 15 minutes)

Companion to the executive talk track. It drops into the talk track at section 3,
"The incident lifecycle with Devin in it", where the slide claims the mechanics.
This is where you stop claiming and show.

What the audience should conclude: the alert starts the work, the diagnosis arrives
before a human opens the laptop, the human approves rather than investigates, and
nothing merges without them.

## Before the meeting, the day before

1. Connect this repository to Devin.
2. Register `incident-demo/playbooks/incident-triage-rca.md` and
   `incident-demo/playbooks/incident-remediation.md` as playbooks.
3. Register the environment blueprint (`blueprint.yaml`) and build the snapshot once,
   so the live session does not spend minutes on `uv sync`.
4. Seed the broken branch and push it:
   `./incident-demo/scripts/seed_incident.sh --push`
5. Optional but much better: set up an automation on the incoming webhook trigger,
   attached to the triage playbook, and export `DEVIN_WEBHOOK_URL`.
6. Rehearse once end to end. Keep the session URL. That session is your fallback.

Checks the morning of the meeting: the branch is still on the remote, the fallback
session still opens, and the seeded endpoint still returns 500 for `window=1`.

## Part 0, optional: two Ask Devin prompts first (3 minutes)

Use this opening with an engineering audience, or when the room needs to see that
Devin understands the service before it is trusted to diagnose it. Skip it for a
30 minute executive slot. Both prompts are Ask Devin, read only, no changes.

```
Which endpoints in this service can return a 5xx from unvalidated query
parameters? Name the file and line for each.
```

```
For /anomalies, what would a triage agent need beyond the code to diagnose a 5xx
spike, and what is missing from this repository today?
```

Then move to the alert. The progression the audience should feel is: read only
discovery, then a scoped diagnosis, then execution under a playbook with a human
gate in front of it.

## Part 1: the alert fires (2 minutes)

Screen: a terminal, and the Devin sessions list next to it.

Say this. "This is a service with a real defect on a branch that is deployed. I am
going to fire the monitor that would page your on-call, and then we are going to
watch what happens without anybody typing a prompt."

```bash
uv run python incident-demo/scripts/fire_alert.py --branch demo/incident-<stamp>
```

`demo/incident-<stamp>` is a placeholder. Substitute the branch name the seed
script printed, or drop `--branch` and it uses the branch you are on.

Show the payload for a few seconds: service, endpoint, first seen, observed rate,
affected callers, and the links to logs, trace and runbook. Then point at the new
session appearing in the list.

The line that matters. "Nobody started that. The monitor did. In your environment
this is Datadog, Dynatrace or ServiceNow instead of a script, and the same webhook
carries the payload."

## Part 2: what triage actually does (4 minutes)

While the session runs, narrate what it is reading, from the session timeline:

- the alert payload, then the runbook for that endpoint
- the logs across the incident window, separating failing from succeeding requests
- the trace summary, down to the span that raised
- the code at the frame the traceback names
- `git log` on the deployed branch, to find the change

Say this. "This is the hour of work your senior engineer does before they know
anything. Reading logs, finding which parameter is different, opening the file,
finding the commit. It is not creative work, and it is exactly what an agent that
never gets paged at 3am is good at."

If the room is quiet, ask: "Who does this today, and how long does it take them?"

## Part 3: the write-up (3 minutes)

Read the diagnosis out from the screen. The parts to point at, in this order:

1. Impact in one sentence.
2. The evidence: every 500 carries `window=1`, `window=12` and `window=24` are
   clean. That single line is the whole diagnosis, and finding it is the work.
3. The root cause: the query parameter is not validated at the API boundary, so a
   domain-level `ValueError` becomes a 500.
4. The culprit change, with the commit and the lines it removed, including the test
   it deleted.
5. The second finding: `window=0` returns 200 with `window: 12`. Wrong numbers,
   no alert, nobody paged.

Land this. "The 500 is the cheap part. Your monitoring already found that. The
finding that pays for this is the one that never pages: a caller asking for one
thing and quietly getting another. That is what reading the whole path gets you."

Honest caveat, say it. "It does not always get it right. The reason this is easy to
approve is the risk profile: when it is right it saves an engineer an hour, and when
it is wrong you have read a write-up and lost two minutes."

## Part 4: the human approves, then the fix (4 minutes)

Approve in one line, in the same session or a new one with the remediation playbook:

```
@playbook:playbook-<id of the remediation playbook you registered> Diagnosis accepted, fix it: validate
at the boundary, keep the domain guard, add the regression tests you say are
missing, and confirm a valid window returns the same anomaly count as before.
```

Point at, as it happens: the failing test written first, `ruff` and `pytest`
running, the smoke test against the endpoint, then the pull request with the
reasoning and the test output in the body.

Say this. "Two gates, and you control both. A human accepted the diagnosis, and a
human merges the pull request. Nothing here needed production access. Devin read
signals and source, which is why the security conversation is smaller than people
expect."

## Part 5: close out (2 minutes)

```
The incident is resolved. Draft the postmortem from
incident-demo/alerts/pagerduty-incident.json and your write-up.
```

Show the draft: timeline, root cause, contributing factors, detection gap, follow
ups. Then close.

"Your incident commander edits a draft instead of writing from a blank page at the
end of a long day. The postmortem is written while the context is still in the
session, not reconstructed on Friday."

## If it goes wrong

| Problem | What you do |
|---|---|
| Session is slow | Open the rehearsal session and walk the same five points. Say you are showing a previous run, do not pretend it is live. |
| Session asks a clarifying question | Answer it on screen. This is a feature, not a stumble: it stops instead of guessing. |
| Diagnosis misses the quiet `window=0` defect | Ask for it: "any request path that returns 200 with the wrong answer?" Then say out loud that you had to ask. |
| Network in the room is unreliable | Screenshots of the five points, in order, and the pull request diff. |
| Someone asks whether the bug was planted | Yes, and say so plainly. The defect and the fix are in the repository, they can read the seeding script, and the reason it is planted is that a real incident cannot be scheduled for 10am. |

## Questions this demo tends to produce

- "Would it work on our stack?" Ask what the alert source is and whether tickets and
  logs are reachable through an integration. Triage without the failure data is code
  reading, and that is the honest constraint.
- "What if it is wrong?" Triage output is a write-up a human reads. Fixes are pull
  requests your existing review process gates.
- "How much does one of these cost?" The platform median for an investigation is in
  section 4 of the talk track. Multiply by their contracted ACU rate.
- "Can it page us instead?" Yes. Automations can post back into the incident
  channel, the ticket or the paging tool.

## Things not to do

- Do not claim a merge rate or a time saving in this demo. This is a synthetic
  repository with one planted defect. Numbers come from the talk track, sourced.
- Do not skip the approval gates to make it look faster. The gates are the reason a
  bank approves it.
- Do not run the live version without a rehearsed fallback.
