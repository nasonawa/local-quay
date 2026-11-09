#!/usr/bin/env bash
#
# run-e2e.sh — run a Playwright test folder inside the official Playwright
# container and store the HTML report in a timestamped folder in the
# current working dir, so every run gets its own report.
#
# The tests folder is mounted READ-ONLY and copied inside the container,
# so the template (e.g. tmp/quay-e2e) is never modified: node_modules,
# screenshots and other run artifacts live only in the container and in
# the report folder.
#
# Usage:
#   ./run-e2e.sh [tests-dir] [-- extra playwright args]
#
#     tests-dir   folder containing playwright.config.ts + tests
#                 (default: ./tmp/quay-e2e — the example template)
#
# Examples:
#   ./run-e2e.sh                              # run the quay-e2e template
#   ./run-e2e.sh tmp/my-tests                 # run another suite
#   ./run-e2e.sh tmp/quay-e2e -- --grep "help menu"
#
# Env overrides:
#   PLAYWRIGHT_IMAGE     container image
#                        (default: mcr.microsoft.com/playwright:v1.64.1-noble)
#   PLAYWRIGHT_BASE_URL  target Quay instance
#                        (default: http://quay-server.example.com:8080)

set -euo pipefail

IMAGE="${PLAYWRIGHT_IMAGE:-mcr.microsoft.com/playwright:v1.64.1-noble}"
BASE_URL="${PLAYWRIGHT_BASE_URL:-http://quay-server.example.com:8080}"

TESTS_DIR="${1:-tmp/quay-e2e}"
if [ "$#" -gt 0 ]; then shift; fi
if [ "${1:-}" = "--" ]; then shift; fi

if [ ! -d "$TESTS_DIR" ]; then
  echo "error: tests folder '$TESTS_DIR' not found" >&2
  exit 1
fi
TESTS_DIR="$(cd "$TESTS_DIR" && pwd)"
if [ ! -f "$TESTS_DIR/playwright.config.ts" ]; then
  echo "error: no playwright.config.ts in $TESTS_DIR" >&2
  exit 1
fi

NAME="$(basename "$TESTS_DIR")"
STAMP="$(date +%Y%m%d-%H%M%S)"
REPORT_DIR="$PWD/${NAME}-report-${STAMP}"
mkdir -p "$REPORT_DIR"

echo ">>> tests:   $TESTS_DIR (mounted read-only)"
echo ">>> report:  $REPORT_DIR"
echo ">>> image:   $IMAGE"
echo ">>> target:  $BASE_URL"
echo

docker run --rm \
  --add-host quay-server.example.com:host-gateway \
  --volume "$TESTS_DIR":/work/tests:ro \
  --volume "$REPORT_DIR":/work/report \
  --workdir /work \
  --env PLAYWRIGHT_HTML_REPORT=/work/report \
  --env PLAYWRIGHT_BASE_URL="$BASE_URL" \
  "$IMAGE" bash -c '
    set -e
    mkdir -p /work/run
    cp -a /work/tests/. /work/run/
    # Drop anything a previous in-folder run may have left in the template
    rm -rf /work/run/node_modules /work/run/test-results \
           /work/run/artifacts /work/run/playwright-report
    cd /work/run
    npm install --no-audit --no-fund
    exec npx playwright test "$@"
  ' run "$@"

echo
echo ">>> done. open the report at: $REPORT_DIR/index.html"
