#!/usr/bin/env bash
#
# Runs the whole collection with Newman and writes an HTML report.
#
# Usage:
#   export CLIENT_ID="your client id"
#   export CLIENT_SECRET="your client secret"
#   export PLAYLIST_ID="your public playlist id"   # optional, see README step 5
#   ./run-tests.sh
#
# The credentials are passed as environment overrides on the command line, so
# they are never written into the environment file that lives in the repository.

set -euo pipefail

cd "$(dirname "$0")"

: "${CLIENT_ID:?Set CLIENT_ID first (see README step 3)}"
: "${CLIENT_SECRET:?Set CLIENT_SECRET first (see README step 3)}"

COLLECTION="../postman/Spotify-API-Testing.postman_collection.json"
ENVIRONMENT="../postman/Spotify-API-Testing.postman_environment.json"

if [ ! -d node_modules ]; then
    echo "Installing the runner (first run only)..."
    npm install --no-audit --no-fund
fi

mkdir -p reports

ARGS=(
    run "$COLLECTION"
    -e "$ENVIRONMENT"
    --env-var "client_id=$CLIENT_ID"
    --env-var "client_secret=$CLIENT_SECRET"
    --reporters cli,htmlextra
    --reporter-htmlextra-export reports/report.html
    --reporter-htmlextra-title "Spotify Web API test run"
    --timeout-request 20000
    --delay-request 150
)

if [ -n "${PLAYLIST_ID:-}" ]; then
    ARGS+=(--env-var "playlist_id=$PLAYLIST_ID")
fi

npx newman "${ARGS[@]}"

echo
echo "HTML report: $(pwd)/reports/report.html"
