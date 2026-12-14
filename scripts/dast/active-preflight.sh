#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"

TARGET="${1:-}"
ENVIRONMENT="${2:-}"
REF="${3:-}"

OUTPUT_ROOT="${ACTIVE_PREFLIGHT_ROOT:-$REPO_ROOT/reports/active-preflight}"

mkdir -p "$OUTPUT_ROOT"

REPORT_DIR="$(mktemp -d \
    "$OUTPUT_ROOT/preflight-$(date -u +%Y%m%dT%H%M%SZ)-XXXX")"

echo "=========================================="
echo "VALIDACION PREVIA DAST ACTIVO"
echo "=========================================="

{
    echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Responsable: Integrante 3"
    echo "Commit: $(git rev-parse HEAD)"
    echo "Tipo: Validacion previa sin escaneo"
    echo "Escaner ejecutado: No"
    echo "Run ID: ${GITHUB_RUN_ID:-local}"
    echo "Run attempt: ${GITHUB_RUN_ATTEMPT:-local}"
    echo "Commit GitHub: ${GITHUB_SHA:-local}"

    if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
        echo "URL: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
    fi

} > "$REPORT_DIR/metadata.txt"

set +e

python3 "$REPO_ROOT/scripts/dast/check-active-scope.py" \
    --target="$TARGET" \
    --environment="$ENVIRONMENT" \
    --ref="$REF" \
    2>&1 | tee "$REPORT_DIR/scope-validation.log"

STATUS=("${PIPESTATUS[@]}")

set -e

RESULT=3

if [ "${STATUS[0]}" -eq 0 ] &&
   [ "${STATUS[1]}" -eq 0 ]; then

    RESULT=0

    echo "Estado alcance: PARAMETROS VALIDOS" \
        >> "$REPORT_DIR/metadata.txt"

else

    echo "Estado alcance: RECHAZADO" \
        >> "$REPORT_DIR/metadata.txt"

fi

echo "Codigo validador: ${STATUS[0]}" \
    >> "$REPORT_DIR/metadata.txt"

echo "Codigo tee: ${STATUS[1]}" \
    >> "$REPORT_DIR/metadata.txt"

echo "Resultado final: $RESULT" \
    >> "$REPORT_DIR/metadata.txt"

echo "Fecha UTC final: $(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    >> "$REPORT_DIR/metadata.txt"

(
    cd "$REPORT_DIR" &&
    sha256sum metadata.txt scope-validation.log \
        > SHA256SUMS.txt &&
    sha256sum --strict -c SHA256SUMS.txt
) || exit 3

echo "Evidencias: $REPORT_DIR"
echo "Codigo final: $RESULT"

exit "$RESULT"
