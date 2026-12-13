#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports; final=0
: > reports/static-status.txt
for t in semgrep gitleaks redocly; do
  rc=0; bash "scripts/run-$t.sh" || rc=$?
  echo "$t: $rc" >> reports/static-status.txt
  case "$rc" in
    0) ;;
    1) [ "$final" = 3 ] || final=1 ;;
    *) final=3 ;;
  esac
done
exit "$final"
