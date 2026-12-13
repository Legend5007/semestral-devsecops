#!/bin/bash
set -euo pipefail
REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

echo "Validando OpenAPI..."
EXIT_CODE=0
redocly lint security/openapi.yaml > "$REPORT_DIR/openapi-lint.txt" 2>&1 || EXIT_CODE=$?

if [ "$EXIT_CODE" -ne 0 ]; then
  echo "❌ Redocly encontró errores en el contrato OpenAPI."
  exit 1
fi
echo "✅ Contrato OpenAPI válido."
exit 0
