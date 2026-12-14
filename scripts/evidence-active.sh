#!/usr/bin/env bash
# Evidencia exclusiva de la prueba de bloqueo preventivo, no de un escaneo.
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
REPORT_DIR="${DAST_ACTIVE_REPORT_DIR:-$REPO_ROOT/reports/dast-active}"
mkdir -p "$REPORT_DIR"

RESULT=3
if [ -s "$REPORT_DIR/execution.log" ] &&
   [ -s "$REPORT_DIR/execution-status.txt" ] &&
   [ "$(cat "$REPORT_DIR/execution-status.txt")" = $'Codigo script: 3\nCodigo tee: 0' ]; then
    RESULT=0
fi

GLOBAL_RESULT="$RESULT"

if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
    if [ "${CLEANUP_OUTCOME:-}" != "success" ] ||
       [ ! -s "$REPORT_DIR/cleanup-active.log" ]; then
        GLOBAL_RESULT=3
    fi
fi

{
    echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Commit: $(git rev-parse HEAD)"
    echo "Commit GitHub: ${GITHUB_SHA:-local}"
    echo "Run ID: ${GITHUB_RUN_ID:-local}"
    echo "Run attempt: ${GITHUB_RUN_ATTEMPT:-local}"
    echo "Resultado limpieza: ${CLEANUP_OUTCOME:-no-verificado}"
    echo "Codigo global de evidencias: $GLOBAL_RESULT"

    if [ "$GLOBAL_RESULT" -ne 0 ]; then
        echo "Estado global: ERROR TECNICO O EVIDENCIA INCOMPLETA"
    elif [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
        echo "Estado global: BLOQUEO Y LIMPIEZA VERIFICADOS"
    else
        echo "Estado global: BLOQUEO VERIFICADO EN PRUEBA LOCAL"
    fi
    echo "Modo: prueba de bloqueo preventivo sin escaner"
    echo "Recursos Docker: no creados por el componente provisional"
    if [ "$RESULT" -eq 0 ]; then
        echo "Estado: BLOQUEO PREVENTIVO CONFIRMADO"
        echo "Codigo del componente: 3"
    else
        echo "Estado: EVIDENCIA INCOMPLETA O RESULTADO INESPERADO"
    fi
    if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
        echo "URL: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
    else
        echo "URL: No aplica - prueba local"
    fi
} > "$REPORT_DIR/metadata.txt"

# Incluir la evidencia disponible aun cuando falte un archivo de ejecucion.
FILES=(metadata.txt)
for FILE in execution.log execution-status.txt cleanup-active.log; do
    if [ -f "$REPORT_DIR/$FILE" ]; then
        FILES+=("$FILE")
    fi
done

if ! (
    cd "$REPORT_DIR" &&
    sha256sum "${FILES[@]}" > SHA256SUMS.txt &&
    sha256sum --strict -c SHA256SUMS.txt
); then
    exit 3
fi

if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
    if [ "${CLEANUP_OUTCOME:-}" != "success" ] ||
       [ ! -s "$REPORT_DIR/cleanup-active.log" ]; then
        echo "ERROR: Evidencia de limpieza incompleta."
        exit 3
    fi
fi

exit "$GLOBAL_RESULT"
