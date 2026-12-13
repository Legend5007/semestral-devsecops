#!/bin/bash
set -euo pipefail
REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

echo "Ejecutando Semgrep..."
EXIT_CODE=0
semgrep scan --config security/semgrep-rules --metrics off --json --output "$REPORT_DIR/semgrep.json" . || EXIT_CODE=$?

# Semgrep: 0 = sin hallazgos, 1 = hallazgos, 2+ = error técnico
if [ "$EXIT_CODE" -ge 2 ]; then
  echo "❌ Semgrep falló técnicamente (Código $EXIT_CODE). Bloqueando."
  exit 3
elif [ "$EXIT_CODE" -eq 1 ]; then
  # Validar que el JSON exista antes de usar jq
  if [ ! -s "$REPORT_DIR/semgrep.json" ]; then
      echo "❌ Semgrep falló: No se generó el reporte JSON."
      exit 3
  fi
  ERROR_COUNT=$(jq '[.results[] | select(.extra.severity == "ERROR")] | length' "$REPORT_DIR/semgrep.json")
  if [ "$ERROR_COUNT" -gt 0 ]; then
    echo "❌ Semgrep encontró $ERROR_COUNT hallazgos ERROR. Bloqueando."
    exit 1
  fi
fi
echo "✅ Semgrep no encontró hallazgos de severidad ERROR."
exit 0
