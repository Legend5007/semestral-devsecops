#!/bin/bash
set -euo pipefail

REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

if [ -n "${BASE_SHA:-}" ] && [ -n "${HEAD_SHA:-}" ]; then
  echo "Escaneando rango del PR: $BASE_SHA..$HEAD_SHA"
  gitleaks git --config .gitleaks.toml --redact=100 --report-format json \
    --report-path "$REPORT_DIR/gitleaks-pr.json" \
    --log-opts="${BASE_SHA}..${HEAD_SHA}" || EXIT_CODE=$?
else
  echo "No se definieron BASE_SHA/HEAD_SHA. Escaneando directorio actual."
  gitleaks dir --config .gitleaks.toml --redact=100 --report-format json \
    --report-path "$REPORT_DIR/gitleaks-dir.json" . || EXIT_CODE=$?
fi

if [ "${EXIT_CODE:-0}" -eq 1 ]; then
  echo "❌ Gitleaks detectó posibles secretos. Bloqueando el PR."
  exit 1
elif [ "${EXIT_CODE:-0}" -ne 0 ]; then
  echo "❌ Gitleaks falló con un error técnico (código $EXIT_CODE)."
  exit 1
fi
echo "✅ Gitleaks no detectó secretos."
