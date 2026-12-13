#!/bin/bash
set -euo pipefail
REPORT_DIR="reports"

echo "Generando metadatos de evidencia..."
# Fecha en UTC y commit evaluado
date -u > "$REPORT_DIR/metadata.txt"
echo "Commit: $(git rev-parse HEAD)" >> "$REPORT_DIR/metadata.txt"

# Verificar que los reportes existan
if [ ! -f "$REPORT_DIR/semgrep.json" ] || [ ! -f "$REPORT_DIR/gitleaks-pr.json" ]; then
    echo "❌ Faltan reportes para generar hashes."
    exit 1
fi

# Generar hashes SHA256 (Página 15 del manual)
cd "$REPORT_DIR"
sha256sum * > SHA256SUMS
echo "✅ Evidencias y hashes generados."
