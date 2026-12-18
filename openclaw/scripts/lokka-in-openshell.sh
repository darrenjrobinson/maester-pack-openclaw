#!/usr/bin/env bash
# MCP stdio launcher: runs Lokka inside its own OpenShell sandbox under a GET-only policy.
# OpenClaw starts this script as the MCP server command. stdout is reserved for MCP, so all setup output is discarded.
# IDs and the certificate path come from a private env file; nothing sensitive is in this repo.
set -euo pipefail
export PATH="$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin"
ENV_FILE="${LOKKA_ENV_FILE:-$HOME/.openclaw/secrets/maester-pack/tenant.env}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
POLICY="${LOKKA_POLICY:-$HERE/../policies/lokka-readonly.yaml}"
IMAGE="${LOKKA_IMAGE:-maester-pack-lokka:2.2.0}"
set -a; . "$ENV_FILE"; set +a
export TENANT_ID="$MAESTER_TENANT_ID" CLIENT_ID="$MAESTER_LOKKA_APP_ID"
NAME="lk-$(date +%s)-$$"; NAME="${NAME:0:19}"          # sandbox names are limited to 19 characters
# Bind the token endpoint to this tenant: render the policy template into a private temp dir.
PDIR="$(mktemp -d)"; chmod 700 "$PDIR"
python3 -I "$HERE/render-policy.py" "$POLICY" "$PDIR/$(basename "$POLICY")"; POLICY="$PDIR/$(basename "$POLICY")"
CHILD=""
cleanup() { [ -n "$CHILD" ] && kill "$CHILD" 2>/dev/null; openshell sandbox delete "$NAME" >/dev/null 2>&1 || true; rm -rf "$PDIR"; }
trap cleanup EXIT
trap 'exit 143' INT TERM                               # exit runs the EXIT trap, which deletes the sandbox
openshell sandbox create --name "$NAME" --from "$IMAGE" --policy "$POLICY" --no-tty --detach \
  --upload "$LOKKA_CERT_PEM:/sandbox/lokka.pem" --env-from TENANT_ID --env-from CLIENT_ID >/dev/null 2>&1
openshell sandbox exec -n "$NAME" --no-login-shell \
  --env HOME=/sandbox --env USE_CERTIFICATE=true --env CERTIFICATE_PATH=/sandbox/lokka.pem --env USE_GRAPH_BETA=false \
  --env LOKKA_DISABLE_TELEMETRY=true --env LOKKA_DISABLE_TOKEN_CACHE=true --env LOKKA_CONFIG_DIR=/sandbox/.lokka \
  -- lokka <&0 &                                        # TENANT_ID and CLIENT_ID are inherited from create --env-from
# Run in the background and wait: bash defers a TERM trap while a foreground child runs, which left the
# sandbox behind when OpenClaw stopped the server. `<&0` keeps MCP stdin attached to the background job.
CHILD=$!
wait "$CHILD"
