#!/usr/bin/env bash
set -euo pipefail
mkdir -p reports
{ echo "UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Commit: $(git rev-parse HEAD)"
  echo "Base: ${BASE_SHA:-local}; Head: ${HEAD_SHA:-local}"
  semgrep --version || echo "Semgrep no disponible"
  gitleaks version || echo "Gitleaks no disponible"
  redocly --version || echo "Redocly no disponible"
} > reports/metadata.txt 2>&1
cd reports
missing=0
for f in semgrep.json gitleaks-pr.json openapi-lint.json openapi-lint.txt static-status.txt; do
  [ -f "$f" ] || { echo "Falta $f"; missing=1; }
done
printf 'Evidencia incompleta: %s\n' "$missing" > evidence-status.txt
files=()
for f in metadata.txt evidence-status.txt static-status.txt semgrep.json semgrep.log gitleaks-pr.json gitleaks.log openapi-lint.json openapi-lint.txt; do
  [ ! -f "$f" ] || files+=("$f")
done
sha256sum "${files[@]}" > SHA256SUMS
sha256sum --strict -c SHA256SUMS
[ "$missing" -eq 0 ] || exit 3
