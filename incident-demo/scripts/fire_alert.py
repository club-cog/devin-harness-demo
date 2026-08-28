"""Fire the demo alert at Devin, the way a monitor would.

With DEVIN_WEBHOOK_URL set, the alert payload is POSTed to a Devin automation
configured on the incoming webhook trigger. Without it, or with --dry-run, the
payload and the prompt are printed so they can be pasted into a session.

Usage:
    uv run python incident-demo/scripts/fire_alert.py --dry-run
    uv run python incident-demo/scripts/fire_alert.py --branch demo/incident-0828-0914
    uv run python incident-demo/scripts/fire_alert.py --alert sentry
"""

from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

DEMO_DIR = Path(__file__).resolve().parents[1]
ALERTS = {
    "datadog": DEMO_DIR / "alerts" / "datadog-monitor-500-spike.json",
    "sentry": DEMO_DIR / "alerts" / "sentry-issue.json",
    "pagerduty": DEMO_DIR / "alerts" / "pagerduty-incident.json",
}
SEEDED_BRANCH_PLACEHOLDER = "demo/incident-SEEDED"

PROMPT = """An alert just fired on the sensor-analytics service. Triage it.

Alert payload:
{payload}

The deployed code is the branch {branch} in this repository. The logs, the trace
summary and the runbook are at the paths listed under "links" in the payload.

Follow the incident triage and RCA playbook. Diagnosis only in this session: no
code changes, no pull request. Post the write-up in the format the playbook
specifies."""


def current_branch() -> str:
    return subprocess.run(
        ["git", "rev-parse", "--abbrev-ref", "HEAD"],
        capture_output=True,
        text=True,
        check=True,
    ).stdout.strip()


def build_payload(alert: str, branch: str) -> dict:
    raw = ALERTS[alert].read_text().replace(SEEDED_BRANCH_PLACEHOLDER, branch)
    return json.loads(raw)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--alert", choices=sorted(ALERTS), default="datadog")
    parser.add_argument(
        "--branch", default=None, help="deployed branch, defaults to the current one"
    )
    parser.add_argument("--dry-run", action="store_true", help="print instead of sending")
    args = parser.parse_args()

    branch = args.branch or current_branch()
    payload = build_payload(args.alert, branch)
    prompt = PROMPT.format(payload=json.dumps(payload, indent=2), branch=branch)
    webhook = os.environ.get("DEVIN_WEBHOOK_URL")

    if args.dry_run or not webhook:
        if not webhook and not args.dry_run:
            print("DEVIN_WEBHOOK_URL is not set, printing instead of sending.\n", file=sys.stderr)
        print(prompt)
        return 0

    body = json.dumps({"alert": payload, "prompt": prompt}).encode()
    try:
        request = urllib.request.Request(
            webhook,
            data=body,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
    except ValueError as error:
        print(f"DEVIN_WEBHOOK_URL is not a usable URL: {error}", file=sys.stderr)
        return 1

    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            print(f"sent {args.alert} alert for {branch}, webhook returned {response.status}")
            print(response.read().decode()[:500])
    except urllib.error.HTTPError as error:
        print(f"webhook returned {error.code}: {error.read().decode()[:500]}", file=sys.stderr)
        return 1
    except urllib.error.URLError as error:
        print(f"could not reach the webhook: {error.reason}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
