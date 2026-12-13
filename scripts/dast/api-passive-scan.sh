#!/usr/bin/env bash

set -euo pipefail

# ==================================================
# PROYECTO SEMESTRAL DEVSECOPS
# Integrante 3 - DAST API Pasivo
# ZAP 2.17.1 + OpenAPI
# ==================================================

REPO_ROOT="$(git rev-parse --show-toplevel)"

TARGET="http://juice-shop:3000"
NETWORK="devsecops-lab"
APP_CONTAINER="juice-shop"

ZAP_VERSION="2.17.1"

ZAP_IMAGE="ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c"

APP_IMAGE="bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd"

SOURCE_SPEC="$REPO_ROOT/security/openapi.yaml"

RULES_FILE="$REPO_ROOT/security/zap/api-passive-rules.tsv"

SCOPE_CHECK="$REPO_ROOT/scripts/dast/check-api-scope.py"

THRESHOLD_CHECK="$REPO_ROOT/scripts/dast/check-thresholds.py"

# ==================================================
# 1. CONFIGURACION DEL ENTORNO
# ==================================================

if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then

    ENVIRONMENT="GitHub Actions"

    DEFAULT_OUTPUT="$GITHUB_WORKSPACE/reports/dast-api"

else

    ENVIRONMENT="Local"

    DEFAULT_OUTPUT="$HOME/proyectos/semestral-i3/reports/api-automated"

fi

OUTPUT_ROOT="${DAST_API_OUTPUT_ROOT:-$DEFAULT_OUTPUT}"

echo "=========================================="
echo "          DAST API PASIVO - I3"
echo "=========================================="
echo "Entorno: $ENVIRONMENT"
echo "Objetivo: $TARGET"
echo "Endpoint: GET /api/Products"
echo "Version ZAP: $ZAP_VERSION"
echo "Modo seguro: -S"
echo "=========================================="

# ==================================================
# 2. VERIFICACIONES PREVIAS
# ==================================================

echo "[1/8] Verificando herramientas..."

docker info > /dev/null 2>&1

python3 -c 'import yaml'

test -s "$SOURCE_SPEC"
test -s "$RULES_FILE"
test -s "$SCOPE_CHECK"
test -s "$THRESHOLD_CHECK"

echo "OK: Herramientas y archivos disponibles."

echo "[2/8] Verificando laboratorio autorizado..."

if [ "$(docker network inspect "$NETWORK" \
    --format '{{.Internal}}')" != "true" ]; then

    echo "ERROR: La red no es interna."
    exit 3

fi

if [ "$(docker inspect "$APP_CONTAINER" \
    --format '{{.State.Running}}')" != "true" ]; then

    echo "ERROR: Juice Shop no esta funcionando."
    exit 3

fi

if [ "$(docker inspect "$APP_CONTAINER" \
    --format '{{if index .NetworkSettings.Networks "devsecops-lab"}}true{{else}}false{{end}}')" != "true" ]; then

    echo "ERROR: Aplicacion fuera de la red autorizada."
    exit 3

fi

if [ "$(docker inspect "$APP_CONTAINER" \
    --format '{{len .NetworkSettings.Networks}}')" -ne 1 ]; then

    echo "ERROR: Aplicacion conectada a redes adicionales."
    exit 3

fi

if [ -n "$(docker port "$APP_CONTAINER")" ]; then

    echo "ERROR: Existen puertos publicados."
    exit 3

fi

EXPECTED_IMAGE_ID="$(docker image inspect "$APP_IMAGE" \
    --format '{{.Id}}')"

RUNNING_IMAGE_ID="$(docker inspect "$APP_CONTAINER" \
    --format '{{.Image}}')"

if [ "$EXPECTED_IMAGE_ID" != "$RUNNING_IMAGE_ID" ]; then

    echo "ERROR: Imagen de aplicacion no autorizada."
    exit 3

fi

echo "OK: Laboratorio aislado e imagen autorizada."

# ==================================================
# 3. PREPARAR EVIDENCIAS
# ==================================================

echo "[3/8] Preparando evidencias..."

mkdir -p "$OUTPUT_ROOT"

REPORT_DIR="$(mktemp -d \
    "$OUTPUT_ROOT/api-passive-$(date -u +%Y%m%dT%H%M%SZ)-XXXX")"

ZAP_WORK="$REPORT_DIR/zap-work"

mkdir -p "$ZAP_WORK"

chgrp "$(id -g)" "$ZAP_WORK"

chmod 770 "$ZAP_WORK"

cp "$RULES_FILE" "$ZAP_WORK/api-passive-rules.tsv"

cp "$RULES_FILE" "$REPORT_DIR/api-passive-rules.tsv"

cp "$SOURCE_SPEC" "$REPORT_DIR/openapi-source.yaml"

echo "Directorio de evidencias: $REPORT_DIR"

# ==================================================
# 4. REGISTRAR METADATOS
# ==================================================

{
    echo "=== METADATOS DAST API ==="
    echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Responsable: Integrante 3"
    echo "Entorno: $ENVIRONMENT"
    echo "Tipo de escaneo: API Pasivo"
    echo "Modo seguro: -S"
    echo "Version ZAP: $ZAP_VERSION"
    echo "Imagen ZAP: $ZAP_IMAGE"
    echo "Imagen aplicacion fijada: $APP_IMAGE"
    echo "ID imagen aplicacion: $RUNNING_IMAGE_ID"
    echo "Objetivo: $TARGET"
    echo "Endpoint autorizado: GET /api/Products"
    echo "Red Docker: $NETWORK"
    echo "Autenticacion: No utilizada"
    echo "Commit: $(git rev-parse HEAD)"

    if [ "$ENVIRONMENT" = "GitHub Actions" ]; then

        echo "Repositorio: $GITHUB_REPOSITORY"
        echo "Commit GitHub: $GITHUB_SHA"
        echo "Run ID: $GITHUB_RUN_ID"

        echo "URL: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"

    else

        echo "URL: No aplica - laboratorio local"

    fi

} > "$REPORT_DIR/metadata.txt"

# ==================================================
# 5. VALIDAR ALCANCE OPENAPI
# ==================================================

echo "[4/8] Validando alcance OpenAPI..."

# Validar la misma copia del contrato que se conserva como evidencia.
set +e

python3 "$SCOPE_CHECK" \
    "$REPORT_DIR/openapi-source.yaml" \
    "$ZAP_WORK/openapi-runtime.json" \
    2>&1 | tee "$REPORT_DIR/scope-validation.log"

SCOPE_STATUS=("${PIPESTATUS[@]}")

set -e

echo "Codigo validador alcance: ${SCOPE_STATUS[0]}" >> "$REPORT_DIR/metadata.txt"
echo "Codigo tee alcance: ${SCOPE_STATUS[1]}" >> "$REPORT_DIR/metadata.txt"

if [ "${SCOPE_STATUS[0]}" -ne 0 ] ||
   [ "${SCOPE_STATUS[1]}" -ne 0 ] ||
   [ ! -s "$ZAP_WORK/openapi-runtime.json" ]; then

    echo "ERROR: Alcance OpenAPI rechazado o error de validacion."
    echo "Estado alcance: RECHAZADO O ERROR DE VALIDACION" >> "$REPORT_DIR/metadata.txt"
    echo "Escaner ejecutado: No" >> "$REPORT_DIR/metadata.txt"
    echo "Resultado final: 3" >> "$REPORT_DIR/metadata.txt"
    echo "Fecha UTC final: $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$REPORT_DIR/metadata.txt"

    # Una negativa debe conservar evidencia sin inventar reportes de ZAP.
    if ! (
        cd "$REPORT_DIR" &&
        sha256sum openapi-source.yaml api-passive-rules.tsv \
            scope-validation.log metadata.txt > SHA256SUMS.txt &&
        sha256sum --strict -c SHA256SUMS.txt
    ); then
        echo "ERROR: No se pudo verificar la evidencia del rechazo."
    fi

    exit 3

fi

echo "Estado alcance: VALIDADO" >> "$REPORT_DIR/metadata.txt"

cp "$ZAP_WORK/openapi-runtime.json" \
   "$REPORT_DIR/openapi-runtime.json"

# ==================================================
# 6. EJECUTAR ESCANEO API PASIVO
# ==================================================

echo "[5/8] Ejecutando ZAP API Scan en modo seguro..."

set +e

docker run --rm \
    --network "$NETWORK" \
    --cap-drop ALL \
    --security-opt no-new-privileges:true \
    --group-add "$(id -g)" \
    -v "$ZAP_WORK:/zap/wrk:rw" \
    "$ZAP_IMAGE" \
    zap-api-scan.py \
    -t openapi-runtime.json \
    -f openapi \
    -S \
    -T 10 \
    -c api-passive-rules.tsv \
    -r zap-api-passive.html \
    -J zap-api-passive.json \
    2>&1 | tee "$REPORT_DIR/scan.log"

STATUS=("${PIPESTATUS[@]}")

set -e

ZAP_RESULT="${STATUS[0]}"
TEE_RESULT="${STATUS[1]}"

FINAL_RESULT=0

case "$ZAP_RESULT" in

    0|2)
        FINAL_RESULT=0
        ;;

    1)
        FINAL_RESULT=1
        ;;

    *)
        FINAL_RESULT=3
        ;;

esac

if [ "$TEE_RESULT" -ne 0 ]; then
    FINAL_RESULT=3
fi

echo "Codigo de salida ZAP: $ZAP_RESULT" \
    >> "$REPORT_DIR/metadata.txt"

echo "Codigo de salida tee: $TEE_RESULT" \
    >> "$REPORT_DIR/metadata.txt"

# ==================================================
# 7. VERIFICAR REPORTES Y UMBRALES
# ==================================================

echo "[6/8] Verificando reportes..."

for FILE in zap-api-passive.html zap-api-passive.json; do

    if [ -s "$ZAP_WORK/$FILE" ]; then

        cp "$ZAP_WORK/$FILE" "$REPORT_DIR/$FILE"

    else

        echo "ERROR: Reporte inexistente: $FILE"

        FINAL_RESULT=3

    fi

done

echo "[7/8] Evaluando umbrales DAST..."

THRESHOLD_RESULT=3

if [ -s "$REPORT_DIR/zap-api-passive.json" ]; then

    set +e

    python3 "$THRESHOLD_CHECK" \
        "$REPORT_DIR/zap-api-passive.json" \
        2>&1 | tee "$REPORT_DIR/thresholds.log"

    STATUS=("${PIPESTATUS[@]}")

    set -e

    THRESHOLD_RESULT="${STATUS[0]}"

    if [ "${STATUS[1]}" -ne 0 ]; then

        THRESHOLD_RESULT=3

    fi

    case "$THRESHOLD_RESULT" in

        0)
            ;;

        1)
            if [ "$FINAL_RESULT" -ne 3 ]; then
                FINAL_RESULT=1
            fi
            ;;

        *)
            FINAL_RESULT=3
            ;;

    esac

else

    echo "Evaluacion omitida: reporte JSON inexistente." \
        > "$REPORT_DIR/thresholds.log"

    FINAL_RESULT=3

fi

echo "Codigo evaluador: $THRESHOLD_RESULT" \
    >> "$REPORT_DIR/metadata.txt"

echo "Resultado final: $FINAL_RESULT" \
    >> "$REPORT_DIR/metadata.txt"

echo "Fecha UTC final: $(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    >> "$REPORT_DIR/metadata.txt"

# ==================================================
# 8. GENERAR HASHES SHA-256
# ==================================================

echo "[8/8] Generando y verificando hashes SHA-256..."

(
    cd "$REPORT_DIR"

    FILES=(
        openapi-source.yaml
        openapi-runtime.json
        api-passive-rules.tsv
        scope-validation.log
        metadata.txt
        scan.log
        thresholds.log
    )

    for FILE in zap-api-passive.html zap-api-passive.json; do

        if [ -f "$FILE" ]; then

            FILES+=("$FILE")

        fi

    done

    sha256sum "${FILES[@]}" > SHA256SUMS.txt

    sha256sum --strict -c SHA256SUMS.txt
)

echo "=========================================="
echo "         RESULTADO FINAL DAST API"
echo "=========================================="

case "$FINAL_RESULT" in

    0)
        if [ "$ZAP_RESULT" -eq 2 ]; then
            echo "ESTADO: APROBADO CON ADVERTENCIAS"
        else
            echo "ESTADO: APROBADO"
        fi
        ;;

    1)
        echo "ESTADO: BLOQUEADO POR POLITICA"
        ;;

    *)
        echo "ESTADO: ERROR TECNICO"
        ;;

esac

echo "Codigo ZAP: $ZAP_RESULT"
echo "Codigo evaluador: $THRESHOLD_RESULT"
echo "Codigo final: $FINAL_RESULT"
echo "Reportes: $REPORT_DIR"
echo "=========================================="

exit "$FINAL_RESULT"
