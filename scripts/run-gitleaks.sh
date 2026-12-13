#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports
command -v gitleaks >/dev/null || exit 3
command -v jq >/dev/null || exit 3
rc=0
if [[ -n "${BASE_SHA:-}" && -n "${HEAD_SHA:-}" ]]; then
  f=reports/gitleaks-pr.json; rm -f "$f"
  gitleaks git --config .gitleaks.toml --redact=100 \
   --exit-code 10 --report-format json --report-path "$f" \
   --log-opts="$BASE_SHA..$HEAD_SHA" . \
   > reports/gitleaks.log 2>&1 || rc=$?
else
  f=reports/gitleaks-dir.json; rm -f "$f"
  gitleaks dir --config .gitleaks.toml --redact=100 \
   --exit-code 10 --report-format json --report-path "$f" . \
   > reports/gitleaks.log 2>&1 || rc=$?
fi
[[ "$rc" == 0 || "$rc" == 10 ]] || exit 3
jq -e 'type=="array"' "$f" >/dev/null || exit 3
n=$(jq length "$f")
if [ "$rc" -eq 10 ] && [ "$n" -gt 0 ]; then exit 1; fi
if [ "$rc" -eq 0 ] && [ "$n" -eq 0 ]; then exit 0; fi
exit 3
