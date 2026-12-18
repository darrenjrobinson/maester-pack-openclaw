#!/usr/bin/env bash
# Shows what a sandbox policy allows and refuses, with unauthenticated requests so the result is the POLICY's answer.
#   demo-egress.sh occfg   zero-network policy: every request is blocked
#   demo-egress.sh ocmcp   read-only Graph policy: GET is allowed, POST and PATCH return policy_denied
set -euo pipefail
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; REPO="$(cd "$HERE/../../../.." && pwd)"
case "${1:-occfg}" in
  occfg) POLICY="$REPO/openclaw/policies/occfg-offline.yaml"; NAME="demo-occfg-$RANDOM" ;;
  ocmcp) POLICY="$REPO/openclaw/policies/ocmcp-graph-arm-readonly.yaml"; NAME="demo-ocmcp-$RANDOM" ;;
  *) echo "usage: demo-egress.sh occfg|ocmcp" >&2; exit 2 ;;
esac
NAME="${NAME:0:19}"
echo "policy: $(basename "$POLICY")"
ENVFROM=()
if grep -q __TENANT_ID__ "$POLICY"; then     # bind the token endpoint to the demo tenant; the rendered copy is private and removed on exit
  ENV_FILE="${MAESTER_ENV_FILE:-$HOME/.openclaw/secrets/maester-pack/tenant.env}"
  PROBE_TENANT="$(grep -m1 '^MAESTER_TENANT_ID=' "$ENV_FILE" | cut -d= -f2- | tr -d "\"'")"; export PROBE_TENANT
  RENDERED="$(mktemp -d)/$(basename "$POLICY")"
  MAESTER_TENANT_ID="$PROBE_TENANT" python3 -I "$REPO/openclaw/scripts/render-policy.py" "$POLICY" "$RENDERED"
  POLICY="$RENDERED"; ENVFROM=(--env-from PROBE_TENANT)
  echo "token endpoint bound to the demo tenant (rendered privately)"
fi
trap 'openshell sandbox delete "$NAME" >/dev/null 2>&1 || true; [ -n "${RENDERED:-}" ] && rm -rf "$(dirname "$RENDERED")"' EXIT
ENC=$(python3 -I -c 'import base64,sys; print(base64.b64encode(open(sys.argv[1]).read().encode("utf-16-le")).decode())' "$REPO/openclaw/scripts/egress-probe.ps1")
openshell sandbox create --name "$NAME" --from maester-pack-sandbox:0.2.0 --policy "$POLICY" --no-keep --no-tty "${ENVFROM[@]}" -- pwsh -NoProfile -EncodedCommand "$ENC" 2>&1 \
  | grep -vE 'Pulling|Extracting|Download|Waiting|Digest|Status:|Requesting|Image already|allocated|Created sandbox|Starting sandbox|Deleted sandbox'
