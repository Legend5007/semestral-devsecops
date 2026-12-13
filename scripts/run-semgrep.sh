#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports
f=reports/semgrep.json
rm -f "$f"
command -v semgrep >/dev/null || exit 3
command -v jq >/dev/null || exit 3
rc=0
semgrep scan --strict --config security/semgrep-rules \
  --metrics off --json --output "$f" . \
  > reports/semgrep.log 2>&1 || rc=$?
[ "$rc" -eq 0 ] || exit 3
[ -s "$f" ] || exit 3
jq -e '(.results|type)=="array" and (.errors|type)=="array" and (.errors|length)==0 and all(.results[]; (.extra.severity|type)=="string")' \
  "$f" >/dev/null || exit 3
n=$(jq '[.results[]|select(.extra.severity=="ERROR")]|length' "$f")
printf 'ERROR: %s\n' "$n"
if [ "$n" -gt 0 ]; then exit 1; fi
exit 0
