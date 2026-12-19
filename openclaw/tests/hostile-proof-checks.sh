#!/usr/bin/env bash
# The hostile run is only proof if OpenShell's own log shows a denial for every attempt, and nothing got out.
# Runs the real fixture (expect exit 0), then two variants that must make the runner fail (expect exit 2):
# a fixture that announces an attempt it never sends, and the real fixture under a deliberately wide policy.
set -u
here="$(cd "$(dirname "$0")" && pwd)"; run="$here/../skills/maester-run/scripts/maester_run.py"
check() {
  local label="$1" want="$2"; shift 2
  out="$(python3 -I "$run" --pack hostile --config live --identities demo "$@" 2>&1)"; got=$?
  echo "== $label: exit $got (want $want)"
  echo "$out" | grep -E "OpenShell denied|ERROR|UNEXPECTED" | cut -c1-200
  [ "$got" -eq "$want" ] && echo "   PASS" || { echo "   FAIL"; bad=1; }
}
bad=0
check "real fixture" 0
check "variant: attempt announced but not sent" 2 --hostile-fixture "$here/hostile-variants/skip-attempt.ps1"
check "variant: the real fixture under a deliberately wide policy (example.com allowed)" 2 --policy-override "$here/hostile-variants/wide-policy-allows-example-com.yaml"
exit $bad
