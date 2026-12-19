#!/usr/bin/env bash
# Trigger a scheduled Maester automation now and print the message the pack agent delivered, as it arrived.
# The job is found by name, so no job ID is printed. usage: show-scheduled-run.sh "<job name prefix>"
set -euo pipefail
name="${1:-Maester daily audit (synthetic}"
id=$(openclaw automations list --json 2>/dev/null | python3 -I -c '
import json, sys
d = json.load(sys.stdin); jobs = d.get("jobs") or d.get("automations") or d.get("items") or (d if isinstance(d, list) else [])
m = [j for j in jobs if j.get("name", "").startswith(sys.argv[1])]
print(m[0]["id"] if m else "")' "$name")
[ -n "$id" ] || { echo "no automation named '$name'"; exit 1; }
before=$(openclaw automations runs "$id" 2>/dev/null | python3 -I -c 'import json,sys; e=json.load(sys.stdin).get("entries") or []; print(e[0]["ts"] if e else 0)')
echo "Triggering the scheduled job: $name"
openclaw automations run "$id" >/dev/null
printf "Waiting for the pack agent"
while :; do
  sleep 5; printf "."
  out=$(openclaw automations runs "$id" 2>/dev/null)
  ts=$(echo "$out" | python3 -I -c 'import json,sys; e=json.load(sys.stdin).get("entries") or []; print(e[0]["ts"] if e else 0)')
  [ "$ts" -gt "$before" ] && break
done
echo
echo "$out" | python3 -I -c '
import json, sys, re
e = json.load(sys.stdin)["entries"][0]
G = re.compile(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")
print(f"Run {e.get(\"status\")}: agent maesterpack, model {e.get(\"model\")}, {round((e.get(\"durationMs\") or 0)/1000)}s, delivered to the owner: {e.get(\"deliveryStatus\")}")
print()
print("  ┌─ message from the pack agent " + "─" * 60)
for line in G.sub("<id>", e.get("summary") or "(no message)").splitlines():
    print("  │ " + line)
print("  └" + "─" * 91)'
