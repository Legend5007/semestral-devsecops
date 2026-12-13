#!/bin/bash
set -euo pipefail

REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

echo "Ejecutando Semgrep..."
# --error no se usa para que el script guarde el JSON antes de fallar
semgrep scan \
  --config security/semgrep-rules \
  --metrics off \
  --json \
  --output "$REPORT_DIR/semgrep.json" \
  . || true

# Evaluar la política: cuántos errores de severidad ERROR hay
ERROR_COUNT=$(jq '[.results[] | select(.extra.severity == "ERROR")] | length' "$REPORT_DIR/semgrep.json")

if [ "$ERROR_COUNT" -gt 0 ]; then
  echo "❌ Semgrep encontró $ERROR_COUNT hallazgos de severidad ERROR. Bloqueando."
  exit 1
else
  echo "✅ Semgrep no encontró hallazgos de severidad ERROR."
  exit 0
fi
