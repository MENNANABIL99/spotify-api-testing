#!/usr/bin/env bash
#
# Spotify API checks that need no Spotify account, no Client ID and no token.
#
# These are the checks behind Section 1 of docs/defect-report.md. They run against
# the live API with curl, so you can reproduce every observation in that report
# before you have any credentials at all.
#
# Usage:  bash scripts/no-credentials-checks.sh
#
# Needs:  curl (macOS and Linux ship with it; on Windows use Git Bash or WSL).

set -uo pipefail

API="https://api.spotify.com/v1"
TOKEN="https://accounts.spotify.com/api/token"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

check() {
    local name="$1" expected="$2" actual="$3"
    if [ "$actual" = "$expected" ]; then
        PASS=$((PASS + 1))
        printf '  PASS  %-56s %s\n' "$name" "$actual"
    else
        FAIL=$((FAIL + 1))
        printf '  FAIL  %-56s expected [%s] got [%s]\n' "$name" "$expected" "$actual"
    fi
}

# fetch <tag> <curl args...> -> prints the HTTP status
fetch() {
    local tag="$1"
    shift
    curl -s -o "$TMP/$tag.body" -D "$TMP/$tag.hdr" -w '%{http_code}' "$@"
}

# header <tag> <header name> -> the header value, or empty
header() {
    grep -i "^$2:" "$TMP/$1.hdr" 2>/dev/null | tr -d '\r' | head -1 | cut -d' ' -f2-
}

# body <tag> -> the response body
body() {
    cat "$TMP/$1.body"
}

# has <haystack> <needle> -> yes or no
has() {
    case "$1" in
        *"$2"*) echo yes ;;
        *) echo no ;;
    esac
}

echo
echo "Spotify Web API - checks that need no account"
echo "Target: $API and $TOKEN"
echo

echo "1. A request with no Authorization header"
status=$(fetch notoken "$API/search?q=daft%20punk&type=track")
check "status is 401" "401" "$status"
check "WWW-Authenticate names missing_token" "yes" "$(has "$(header notoken WWW-Authenticate)" 'error="missing_token"')"
check "body error.status is 401" "yes" "$(has "$(body notoken)" '"status": 401')"
check "body message is the generic one" "yes" "$(has "$(body notoken)" 'Missing/invalid/expired access token')"

echo
echo "2. A request with a made-up token"
status=$(fetch badtoken -H "Authorization: Bearer invalidtoken123" "$API/albums/4aawyAB9vmqN3uQ7FjRGTy")
check "status is 401" "401" "$status"
check "WWW-Authenticate names invalid_token" "yes" "$(has "$(header badtoken WWW-Authenticate)" 'error="invalid_token"')"
check "body message is identical to case 1" "yes" "$(has "$(body badtoken)" 'Missing/invalid/expired access token')"

echo
echo "3. A request with an empty Bearer value (what an empty token variable sends)"
status=$(fetch emptybearer -H "Authorization: Bearer" "$API/search?q=daft%20punk&type=track")
check "status is 401" "401" "$status"
check "WWW-Authenticate names invalid_token" "yes" "$(has "$(header emptybearer WWW-Authenticate)" 'error="invalid_token"')"

echo
echo "4. A request with the wrong auth scheme (Basic belongs on the token endpoint)"
status=$(fetch basic -H "Authorization: Basic Zm9vOmJhcg==" "$API/search?q=daft%20punk&type=track")
check "status is 401" "401" "$status"

echo
echo "5. Token endpoint - wrong client credentials"
status=$(fetch tokbad -X POST "$TOKEN" \
    -H "Authorization: Basic Ym9ndXM6Ym9ndXM=" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=client_credentials")
check "status is 400" "400" "$status"
check "error is invalid_client" "yes" "$(has "$(body tokbad)" '"error":"invalid_client"')"

echo
echo "6. Token endpoint - grant_type missing"
status=$(fetch tokno -X POST "$TOKEN" \
    -H "Authorization: Basic Ym9ndXM6Ym9ndXM=" \
    -H "Content-Type: application/x-www-form-urlencoded")
check "status is 400" "400" "$status"
check "error is unsupported_grant_type" "yes" "$(has "$(body tokno)" '"error":"unsupported_grant_type"')"

echo
echo "7. Token endpoint - a flow this app may not use (password)"
status=$(fetch tokpw -X POST "$TOKEN" \
    -H "Authorization: Basic Ym9ndXM6Ym9ndXM=" \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "grant_type=password&username=test&password=test")
check "status is 400" "400" "$status"
check "error is unsupported_grant_type" "yes" "$(has "$(body tokpw)" '"error":"unsupported_grant_type"')"
check "no error_description in this one (OBS-03)" "no" "$(has "$(body tokpw)" 'error_description')"

echo
echo "8. Token endpoint - called with GET instead of POST"
status=$(fetch tokget "$TOKEN")
check "status is 405" "405" "$status"
check "content-type is text/html, not JSON (OBS-02)" "yes" "$(has "$(header tokget Content-Type)" 'text/html')"

echo
echo "9. A path that does not exist"
status=$(fetch nopath "$API/notarealendpoint")
check "status is 410, not 404 (OBS-04)" "410" "$status"
check "the error message is empty (OBS-04)" "yes" "$(has "$(body nopath)" '"message": ""')"

echo
echo "-------------------------------------------------------------"
printf 'Checks: %d   Passed: %d   Failed: %d\n' "$((PASS + FAIL))" "$PASS" "$FAIL"
echo "-------------------------------------------------------------"
echo
echo "What these mean is written up in docs/defect-report.md, Section 1."
echo "Two of them (OBS-01 and OBS-04) are the kind of thing worth mentioning in an interview."
echo

if [ "$FAIL" -ne 0 ]; then
    echo "At least one check did not match. If the API changed, that is a finding: record it in the report."
    exit 1
fi

exit 0
