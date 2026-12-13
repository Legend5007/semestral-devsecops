#!/bin/bash
set -euo pipefail

FAILED=0
TECH_ERROR=0

bash scripts/run-semgrep.sh || { [ $? -eq 3 ] && TECH_ERROR=1; FAILED=1; }
bash scripts/run-gitleaks.sh || { [ $? -eq 3 ] && TECH_ERROR=1; FAILED=1; }
bash scripts/run-redocly.sh || { [ $? -eq 3 ] && TECH_ERROR=1; FAILED=1; }

if [ "$TECH_ERROR" -eq 1 ]; then
  echo "❌ Error técnico en las herramientas de seguridad. Bloqueando."
  exit 3
elif [ "$FAILED" -eq 1 ]; then
  echo "❌ Hallazgos de seguridad detectados. Bloqueando PR."
  exit 1
fi

echo "✅ Todas las pruebas de seguridad pasaron."
exit 0
