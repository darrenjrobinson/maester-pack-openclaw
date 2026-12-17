#!/usr/bin/env bash
# Run a command and save its output, with timestamp and exit code, as evidence.
# usage: evidence/scripts/capture.sh <day-number> <label> -- <command...>
# Output: evidence/day<N>/<label>.txt   (never run this on commands that print secrets)
set -u
day="$1"; label="$2"; shift 2
[ "${1:-}" = "--" ] && shift
dir="$(cd "$(dirname "$0")/.." && pwd)/day${day}"
mkdir -p "$dir"
out="$dir/${label}.txt"
{
  echo "# captured: $(date -Is)"
  echo "# host:     $(hostname)"
  echo "# command:  $*"
  echo
  "$@" 2>&1
  rc=$?
  echo
  echo "# exit: $rc"
} | tee "$out"
