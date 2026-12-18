#!/usr/bin/env bash
# Run the hostile fixture once through the same runner path as the real packs.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
python3 -I "$here/maester_run.py" --pack hostile --config live --identities demo
