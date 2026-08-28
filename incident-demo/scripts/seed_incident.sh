#!/usr/bin/env bash
# Create the broken branch the demo incident is about.
#
# Reintroduces two defects on /anomalies as one plausible feature commit:
#   1. the window query parameter is no longer validated at the API boundary
#   2. window=0 is treated as "not supplied" and silently becomes the default
# The commit also deletes the tests that pinned both behaviours, which is a
# detail worth pointing at during the root cause step.
#
# Usage: ./incident-demo/scripts/seed_incident.sh [--push] [--branch NAME]

set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

push=0
branch="demo/incident-$(date -u +%m%d-%H%M)"

while [ $# -gt 0 ]; do
  case "$1" in
    --push) push=1 ;;
    --branch) branch="$2"; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

if [ -n "$(git status --porcelain)" ]; then
  echo "working tree is not clean, commit or stash first" >&2
  exit 1
fi

for marker in \
  'src/sensor_analytics/api.py:ge=2' \
  'src/sensor_analytics/analysis.py:window is None' \
  'tests/test_api.py:def test_anomalies_rejects_window_below_two():' \
  'tests/test_analysis.py:def test_find_anomalies_window_zero_is_rejected_not_defaulted():'; do
  file="${marker%%:*}"
  if ! grep -qF -- "${marker#*:}" "$file"; then
    echo "$file: expected code not found, is this branch already seeded?" >&2
    exit 1
  fi
done

git checkout -q -b "$branch"

python3 - <<'PY'
import pathlib
import re
import sys

def patch(path, old, new):
    file = pathlib.Path(path)
    text = file.read_text()
    if old not in text:
        sys.exit(f"{path}: expected code not found, is this branch already seeded?")
    file.write_text(text.replace(old, new, 1))

patch(
    "src/sensor_analytics/api.py",
    "    window: int = Query(default=DEFAULT_CONFIG.anomaly_window, ge=2),",
    "    window: int = DEFAULT_CONFIG.anomaly_window,",
)
patch(
    "src/sensor_analytics/api.py",
    "from fastapi import FastAPI, HTTPException, Query",
    "from fastapi import FastAPI, HTTPException",
)
patch(
    "src/sensor_analytics/analysis.py",
    "    window = config.anomaly_window if window is None else window",
    "    window = window or config.anomaly_window",
)

for path, marker in (
    ("tests/test_api.py", "def test_anomalies_rejects_window_below_two():"),
    ("tests/test_analysis.py", "def test_find_anomalies_window_zero_is_rejected_not_defaulted():"),
):
    file = pathlib.Path(path)
    text = file.read_text()
    if marker not in text:
        sys.exit(f"{path}: expected test not found, is this branch already seeded?")
    text = re.sub(r"\n\n\n" + re.escape(marker) + r".*?(?=\n\n\n|\Z)", "", text, flags=re.S)
    file.write_text(text.rstrip() + "\n")
PY

git add -A src tests
git commit -q -m "feat(api): make the anomaly window caller configurable

fleet-dashboard wants to pick its own rolling window per view instead of
being stuck with the service default." --author "Demo Engineer <demo@example.com>"

echo "seeded $branch at $(git rev-parse --short HEAD)"

if [ "$push" -eq 1 ]; then
  git push -q -u origin "$branch"
  echo "pushed $branch"
fi

cat <<EOF

The broken behaviour is now live on this branch:

  uv sync --extra dev
  uv run uvicorn sensor_analytics.api:app --port 8000 &
  sleep 3
  curl -s -o /dev/null -w '%{http_code}\n' 'http://localhost:8000/anomalies?device_id=dev-001&window=1'   # 500
  curl -s 'http://localhost:8000/anomalies?device_id=dev-001&window=0' | head -c 120                      # 200, window: 12

Next: uv run python incident-demo/scripts/fire_alert.py --branch $branch
EOF
