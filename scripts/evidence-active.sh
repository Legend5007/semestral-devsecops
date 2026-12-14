#!/usr/bin/env bash

set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"

REPORT_DIR="${DAST_ACTIVE_REPORT_DIR:-$ROOT/reports/dast-active}"

mkdir -p "$REPORT_DIR"

MODE="UNKNOWN"

if [ -s "$REPORT_DIR/execution-mode.txt" ]; then
    MODE="$(cat "$REPORT_DIR/execution-mode.txt")"
fi

RESULT=3
STATE="EVIDENCIA INCOMPLETA O ERROR TECNICO"

if [ -s "$REPORT_DIR/execution.log" ] &&
   [ -s "$REPORT_DIR/execution-status.txt" ]; then

    STATUS="$(cat "$REPORT_DIR/execution-status.txt")"

    if [ "$MODE" = "PREVENTIVE" ] &&
       [ "$STATUS" = $'Codigo script: 3\nCodigo tee: 0' ] &&
       grep -q 'ESTADO: BLOQUEADO' "$REPORT_DIR/execution.log"; then

        RESULT=0
        STATE="BLOQUEO PREVENTIVO VERIFICADO"

    elif [ "$MODE" = "SCAN_COMPLETED" ]; then

        COMPLETE=1

        for FILE in \
            authorization.json \
            active-plan.yaml \
            lab-preparation.log \
            readiness.log \
            scan.log \
            zap-status.txt \
            zap-active.json \
            zap-active.html \
            thresholds.log
        do
            if [ ! -s "$REPORT_DIR/$FILE" ]; then
                COMPLETE=0
            fi
        done

        if [ "$COMPLETE" -eq 1 ]; then

            case "$STATUS" in

                $'Codigo script: 0\nCodigo tee: 0')
                    RESULT=0
                    STATE="ANALISIS COMPLETADO - UMBRALES SUPERADOS"
                    ;;

                $'Codigo script: 1\nCodigo tee: 0')
                    RESULT=0
                    STATE="ANALISIS COMPLETADO - BLOQUEO DE SEGURIDAD"
                    ;;

            esac
        fi
    fi
fi

if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then

    if [ "${CLEANUP_OUTCOME:-}" != "success" ] ||
       [ ! -s "$REPORT_DIR/cleanup-active.log" ]; then

        RESULT=3
        STATE="ERROR DE LIMPIEZA O EVIDENCIA INCOMPLETA"

    fi
fi

{
    echo "Fecha UTC: $(date -u +%FT%TZ)"
    echo "Responsable: Integrante 3"
    echo "Commit: $(git rev-parse HEAD)"
    echo "Commit GitHub: ${GITHUB_SHA:-local}"
    echo "Run ID: ${GITHUB_RUN_ID:-local}"
    echo "Run attempt: ${GITHUB_RUN_ATTEMPT:-local}"
    echo "Modo: $MODE"
    echo "Estado: $STATE"
    echo "Version ZAP fijada: 2.17.1"
    echo "Objetivo: http://juice-shop:3000"
    echo "Limpieza: ${CLEANUP_OUTCOME:-no-verificada}"
    echo "Codigo global de evidencias: $RESULT"

    if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
        echo "URL: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
    fi

} > "$REPORT_DIR/metadata.txt"

(
    cd "$REPORT_DIR"

    find . -maxdepth 1 -type f \
        ! -name SHA256SUMS.txt \
        -print0 |
        sort -z |
        xargs -0 -r sha256sum \
        > SHA256SUMS.txt

    sha256sum --strict -c SHA256SUMS.txt
) || exit 3

cat "$REPORT_DIR/metadata.txt"

exit "$RESULT"
