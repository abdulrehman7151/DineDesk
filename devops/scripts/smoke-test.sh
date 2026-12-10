#!/usr/bin/env bash
# Post-deploy smoke test (also a Jenkins stage). Usage:
#   BASE_URL=http://<EC2-IP>:30000 bash scripts/smoke-test.sh
set -euo pipefail
BASE_URL="${BASE_URL:-http://localhost:30000}"
echo "Smoke-testing $BASE_URL"
curl -f -s "$BASE_URL/" | grep -qi "DineDesk" && echo "OK: homepage contains DineDesk"
curl -f -s "$BASE_URL/signin" | grep -qi "Sign in" && echo "OK: sign-in page renders"
code=$(curl -s -o /dev/null -w "%{http_code}" "$BASE_URL/r/does-not-exist-xyz")
echo "Guest route status: $code (200 or 404 expected, never 500)"
[ "$code" = "200" ] || [ "$code" = "404" ] || { echo "FAIL: unexpected status $code"; exit 1; }
echo "Smoke test passed."
