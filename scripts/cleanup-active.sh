#!/usr/bin/env bash
set -euo pipefail

mkdir -p reports/dast-active

main() {
    : "${GITHUB_RUN_ID:?Falta GITHUB_RUN_ID}"
    : "${GITHUB_RUN_ATTEMPT:?Falta GITHUB_RUN_ATTEMPT}"
    : "${GITHUB_REPOSITORY:?Falta GITHUB_REPOSITORY}"

    local token="${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}"
    local owner="${GITHUB_REPOSITORY}:${GITHUB_RUN_ID}:${GITHUB_RUN_ATTEMPT}"

    local app="juice-shop-active-${token}"
    local zap="zap-active-${token}"
    local network="devsecops-active-${token}"
    local result=0

    echo "===== LIMPIEZA DAST ACTIVO ====="
    echo "Fecha UTC: $(date -u +%FT%TZ)"
    echo "Ejecucion: $token"

    if ! docker info >/dev/null; then
        echo "ERROR: Docker no disponible."
        return 3
    fi

    lookup() {
        local kind="$1" name="$2"

        if [ "$kind" = container ]; then
            docker container ls -a --no-trunc \
                --format '{{.ID}} {{.Names}}'
        else
            docker network ls --no-trunc \
                --format '{{.ID}} {{.Name}}'
        fi | awk -v name="$name" '$2 == name {print $1}'
    }

    cleanup_resource() {
        local kind="$1" name="$2"
        local id actual remaining format

        if ! id="$(lookup "$kind" "$name")"; then
            echo "ERROR: No se pudo consultar $name"
            return 1
        fi

        if [ -z "$id" ]; then
            echo "OK: $name ya no existe."
            return 0
        fi

        if [[ ! "$id" =~ ^[0-9a-f]{64}$ ]]; then
            echo "ERROR: Identificador invalido o ambiguo: $name"
            return 1
        fi

        if [ "$kind" = container ]; then
            format='{{index .Config.Labels "devsecops.owner"}}'
        else
            format='{{index .Labels "devsecops.owner"}}'
        fi

        if ! actual="$(docker "$kind" inspect \
            --format "$format" "$id")"; then
            echo "ERROR: No se pudo verificar $name"
            return 1
        fi

        if [ "$actual" != "$owner" ]; then
            echo "ERROR: Recurso ajeno o sin etiqueta: $name"
            return 1
        fi

        echo "Eliminando $kind: $name"

        if [ "$kind" = container ]; then
            docker container rm -f "$id" || return 1
        else
            docker network rm "$id" || return 1
        fi

        remaining="$(lookup "$kind" "$name")" || return 1

        if [ -n "$remaining" ]; then
            echo "ERROR: El recurso todavia existe."
            return 1
        fi

        echo "OK: Eliminacion verificada."
    }

    cleanup_resource container "$zap" || result=1
    cleanup_resource container "$app" || result=1
    cleanup_resource network "$network" || result=1

    if [ "$result" -ne 0 ]; then
        echo "ERROR: Limpieza incompleta."
        return 3
    fi

    echo "OK: Limpieza completada y verificada."
}

main 2>&1 | tee reports/dast-active/cleanup-active.log
