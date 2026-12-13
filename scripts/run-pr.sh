#!/bin/bash
set -euo pipefail

FAILED=0

bash scripts/run-semgrep.sh || FAILED=1
bash scripts/run-gitleaks.sh || FAILED=1
# Redocly fallará por ahora porque openapi.yaml no existe aún, lo comentamos o dejamos que falle.
# Lo ideal es que I3 o tú creen el archivo pronto.
bash scripts/run-redocly.sh || FAILED=1

if [ "$FAILED" -eq 1 ]; then
  echo "❌ Una o más herramientas de seguridad fallaron. Bloqueando PR."
  exit 1
fi
echo "✅ Todas las pruebas de seguridad pasaron."
exit 0
