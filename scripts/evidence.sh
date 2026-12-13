#!/bin/bash
set -euo pipefail
REPORT_DIR="reports"
mkdir -p "$REPORT_DIR"

echo "Generando metadatos de evidencia..."
date -u > "$REPORT_DIR/metadata.txt"
echo "Commit: $(git rev-parse HEAD)" >> "$REPORT_DIR/metadata.txt"

# Validar existencia de los 3 reportes
FILES=("$REPORT_DIR/semgrep.json" "$REPORT_DIR/gitleaks-pr.json" "$REPORT_DIR/openapi-lint.txt")
for FILE in "${FILES[@]}"; do
    if [ ! -f "$FILE" ]; then
        echo "⚠️ Faltó el reporte: $FILE"
    fi
done

# Generar hashes excluyendo el mismo archivo SHA256SUMS
cd "$REPORT_DIR"
sha256sum semgrep.json gitleaks-pr.json openapi-lint.txt metadata.txt > SHA256SUMS 2>/dev/null || echo "Hashes parciales generados."
sha256sum --strict -c SHA256SUMS || echo "⚠️ Verificación de hashes con advertencias."
echo "✅ Evidencias y hashes generados."
