#!/bin/bash
set -euo pipefail

REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

echo "Validando OpenAPI..."
npx --no-install redocly lint security/openapi.yaml > "$REPORT_DIR/openapi-lint.txt" 2>&1 || EXIT_CODE=$?

if [ "${EXIT_CODE:-0}" -eq 1 ]; then
  echo "❌ Redocly encontró errores en el contrato OpenAPI."
  cat "$REPORT_DIR/openapi-lint.txt"
  exit 1
elif [ "${EXIT_CODE:-0}" -ne 0 ]; then
  echo "❌ Redocly falló con error técnico."
  exit 1
fi
echo "✅ Contrato OpenAPI válido."
