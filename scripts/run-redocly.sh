#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports
command -v redocly >/dev/null || exit 3
command -v jq >/dev/null || exit 3
[ -s security/openapi.yaml ] || exit 3
rc=0
redocly lint --config security/redocly.yaml --format=json \
 security/openapi.yaml > reports/openapi-lint.json \
 2> reports/openapi-lint.txt || rc=$?
jq -e '(.problems|type)=="array" and (.totals.errors|type)=="number"' \
 reports/openapi-lint.json >/dev/null || exit 3
n=$(jq '.totals.errors' reports/openapi-lint.json)
if [ "$rc" -eq 1 ] && [ "$n" -gt 0 ]; then exit 1; fi
if [ "$rc" -eq 0 ] && [ "$n" -eq 0 ]; then exit 0; fi
exit 3
