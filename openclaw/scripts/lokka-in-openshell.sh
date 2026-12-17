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
cleanup() { openshell sandbox delete "$NAME" >/dev/null 2>&1 || true; }
trap cleanup EXIT INT TERM
openshell sandbox create --name "$NAME" --from "$IMAGE" --policy "$POLICY" --no-tty --detach \
  --upload "$LOKKA_CERT_PEM:/sandbox/lokka.pem" --env-from TENANT_ID --env-from CLIENT_ID >/dev/null 2>&1
openshell sandbox exec -n "$NAME" --no-login-shell \
  --env HOME=/sandbox --env USE_CERTIFICATE=true --env CERTIFICATE_PATH=/sandbox/lokka.pem --env USE_GRAPH_BETA=false \
  --env LOKKA_DISABLE_TELEMETRY=true --env LOKKA_DISABLE_TOKEN_CACHE=true --env LOKKA_CONFIG_DIR=/sandbox/.lokka \
  --env "TENANT_ID=$TENANT_ID" --env "CLIENT_ID=$CLIENT_ID" -- lokka
