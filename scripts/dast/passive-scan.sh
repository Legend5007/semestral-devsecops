#!/usr/bin/env bash

set -euo pipefail

# ==================================================
# PROYECTO SEMESTRAL DEVSECOPS
# Integrante 3 - Analisis dinamico DAST
# Herramienta: ZAP 2.17.1
# Tipo de escaneo: Pasivo
# ==================================================

REPO_ROOT="$(git rev-parse --show-toplevel)"

TARGET="http://juice-shop:3000"
NETWORK="devsecops-lab"
APP_CONTAINER="juice-shop"

ZAP_VERSION="2.17.1"

ZAP_IMAGE="ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c"

APP_IMAGE="bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd"
RULES_FILE="$REPO_ROOT/security/zap/passive-rules.tsv"
THRESHOLD_CHECK="$REPO_ROOT/scripts/dast/check-thresholds.py"

# ==================================================
# 1. CONFIGURACION DEL ENTORNO
# ==================================================

if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then
    ENVIRONMENT="GitHub Actions"
    DEFAULT_OUTPUT="$GITHUB_WORKSPACE/reports/dast"
else
    ENVIRONMENT="Local"
    DEFAULT_OUTPUT="$HOME/proyectos/semestral-i3/reports"
fi

OUTPUT_ROOT="${DAST_OUTPUT_ROOT:-$DEFAULT_OUTPUT}"

echo "=========================================="
echo "       ANALISIS DAST PASIVO - ZAP"
echo "=========================================="
echo "Entorno: $ENVIRONMENT"
echo "Objetivo: $TARGET"
echo "Version ZAP: $ZAP_VERSION"
echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "=========================================="

# ==================================================
# 2. VERIFICACIONES PREVIAS
# ==================================================

echo "[1/7] Verificando Docker..."

if ! docker info > /dev/null 2>&1; then
    echo "ERROR: Docker Engine no esta disponible."
    exit 3
fi

echo "OK: Docker disponible."

echo "[2/7] Verificando alcance y red aislada..."

if ! docker network inspect "$NETWORK" > /dev/null 2>&1; then
    echo "ERROR: La red $NETWORK no existe."
    exit 3
fi

if [ "$(docker network inspect "$NETWORK" --format '{{.Internal}}')" != "true" ]; then
    echo "ERROR: La red Docker no es interna."
    exit 3
fi

echo "OK: Red interna verificada."

echo "[3/7] Verificando aplicacion..."

if ! docker inspect "$APP_CONTAINER" > /dev/null 2>&1; then
    echo "ERROR: El contenedor Juice Shop no existe."
    exit 3
fi

if [ "$(docker inspect "$APP_CONTAINER" --format '{{.State.Running}}')" != "true" ]; then
    echo "ERROR: Juice Shop no esta funcionando."
    exit 3
fi

if [ "$(docker inspect "$APP_CONTAINER" --format '{{if index .NetworkSettings.Networks "devsecops-lab"}}true{{else}}false{{end}}')" != "true" ]; then
    echo "ERROR: Juice Shop no pertenece a la red autorizada."
    exit 3
fi

if [ "$(docker inspect "$APP_CONTAINER" --format '{{len .NetworkSettings.Networks}}')" -ne 1 ]; then
    echo "ERROR: Juice Shop esta conectado a redes adicionales."
    exit 3
fi

if ! PORTS="$(docker port "$APP_CONTAINER")"; then
    echo "ERROR: No se pudieron verificar los puertos."
    exit 3
fi

if [ -n "$PORTS" ]; then
    echo "ERROR: Juice Shop tiene puertos publicados."
    exit 3
fi

if ! EXPECTED_IMAGE_ID="$(docker image inspect "$APP_IMAGE" --format '{{.Id}}')" ||
   ! RUNNING_IMAGE_ID="$(docker inspect "$APP_CONTAINER" --format '{{.Image}}')" ||
   [ -z "$EXPECTED_IMAGE_ID" ] ||
   [ "$EXPECTED_IMAGE_ID" != "$RUNNING_IMAGE_ID" ]; then
    echo "ERROR: Imagen de aplicacion no autorizada o no disponible."
    exit 3
fi

echo "OK: Imagen autorizada verificada."

if ! command -v python3 >/dev/null 2>&1 || [ ! -s "$THRESHOLD_CHECK" ]; then
    echo "ERROR: Evaluador de umbrales no disponible."
    exit 3
fi

if [ ! -s "$RULES_FILE" ]; then
    echo "ERROR: No se encuentra la configuracion de reglas ZAP."
    exit 3
fi

echo "OK: Aplicacion y configuracion verificadas."

# ==================================================
# 3. PREPARACION DE REPORTES
# ==================================================

echo "[4/7] Preparando carpeta de evidencias..."

mkdir -p "$OUTPUT_ROOT"

REPORT_DIR="$(mktemp -d "$OUTPUT_ROOT/passive-$(date -u +%Y%m%dT%H%M%SZ)-XXXX")"

ZAP_WORK="$REPORT_DIR/zap-work"

mkdir -p "$ZAP_WORK"

# Permitir que el usuario interno de ZAP escriba reportes.
# La carpeta superior creada por mktemp permanece privada.
chgrp "$(id -g)" "$ZAP_WORK"
chmod 770 "$ZAP_WORK"

cp "$RULES_FILE" "$ZAP_WORK/passive-rules.tsv"
cp "$RULES_FILE" "$REPORT_DIR/passive-rules.tsv"

echo "Directorio de reportes: $REPORT_DIR"

# ==================================================
# 4. METADATOS Y TRAZABILIDAD
# ==================================================

{
    echo "=== METADATOS DEL ANALISIS DAST ==="

    echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Responsable: Integrante 3"
    echo "Tipo de escaneo: Pasivo"
    echo "Objetivo: $TARGET"
    echo "Red Docker: $NETWORK"
    echo "Version ZAP: $ZAP_VERSION"
    echo "Imagen ZAP: $ZAP_IMAGE"

    echo "Imagen aplicacion fijada: $APP_IMAGE"
    echo "Imagen aplicacion: $RUNNING_IMAGE_ID"

    echo "Entorno: $ENVIRONMENT"

    echo "Commit: $(git rev-parse HEAD)"

    if [ "${GITHUB_ACTIONS:-false}" = "true" ]; then

        echo "Repositorio: $GITHUB_REPOSITORY"
        echo "Commit GitHub: $GITHUB_SHA"
        echo "Run ID: $GITHUB_RUN_ID"

        echo "URL: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"

    else

        echo "URL: No aplica - laboratorio local"

    fi

} > "$REPORT_DIR/metadata.txt"

# ==================================================
# 5. EJECUCION DEL ESCANEO PASIVO
# ==================================================

echo "[5/7] Ejecutando ZAP Baseline Scan..."
echo "=========================================="

# Desactivar temporalmente la salida automatica
# para capturar correctamente los codigos de salida.

set +e

docker run --rm \
    --pull=never \
    --cap-drop ALL \
    --security-opt no-new-privileges:true \
    --group-add "$(id -g)" \
    --network "$NETWORK" \
    -v "$ZAP_WORK:/zap/wrk:rw" \
    "$ZAP_IMAGE" \
    zap-baseline.py \
    -t "$TARGET" \
    -m 2 \
    -T 10 \
    -c passive-rules.tsv \
    -r zap-baseline.html \
    -J zap-baseline.json \
    2>&1 | tee "$REPORT_DIR/scan.log"

STATUS=("${PIPESTATUS[@]}")

set -e

ZAP_RESULT="${STATUS[0]}"
TEE_RESULT="${STATUS[1]}"
case "$ZAP_RESULT" in
    0|1|2) RESULT="$ZAP_RESULT" ;;
    *) RESULT=3 ;;
esac

if [ "$TEE_RESULT" -ne 0 ]; then
    echo "ERROR: No se pudo guardar correctamente el registro."
    RESULT=3
fi

echo "=========================================="
echo "Codigo de salida original de ZAP: $ZAP_RESULT"

echo "Codigo de salida ZAP: $ZAP_RESULT" >> "$REPORT_DIR/metadata.txt"
echo "Codigo de salida tee: $TEE_RESULT" >> "$REPORT_DIR/metadata.txt"

# ==================================================
# 6. VERIFICACION DE REPORTES Y HASHES
# ==================================================

echo "[6/7] Verificando reportes generados..."

for FILE in zap-baseline.html zap-baseline.json zap.yaml; do

    if [ -s "$ZAP_WORK/$FILE" ]; then
        cp "$ZAP_WORK/$FILE" "$REPORT_DIR/$FILE"
    fi

done

if [ ! -s "$REPORT_DIR/zap-baseline.html" ]; then
    echo "ERROR: No se genero el reporte HTML."
    RESULT=3
fi

if [ ! -s "$REPORT_DIR/zap-baseline.json" ]; then
    echo "ERROR: No se genero el reporte JSON."
    RESULT=3
fi

# Evaluar el JSON antes de cerrar los metadatos y hashes.
THRESHOLD_RESULT=3
if [ -s "$REPORT_DIR/zap-baseline.json" ]; then
    set +e
    python3 "$THRESHOLD_CHECK" "$REPORT_DIR/zap-baseline.json" \
        2>&1 | tee "$REPORT_DIR/thresholds.log"
    STATUS=("${PIPESTATUS[@]}")
    set -e
    THRESHOLD_RESULT="${STATUS[0]}"
    if [ "${STATUS[1]}" -ne 0 ]; then
        THRESHOLD_RESULT=3
    fi
    case "$THRESHOLD_RESULT" in
        0) ;;
        1) if [ "$RESULT" -ne 3 ]; then RESULT=1; fi ;;
        *) RESULT=3 ;;
    esac
else
    echo "Evaluacion omitida: reporte JSON inexistente." > "$REPORT_DIR/thresholds.log"
    RESULT=3
fi

case "$RESULT" in
    0|2) FINAL_RESULT=0 ;;
    1) FINAL_RESULT=1 ;;
    *) FINAL_RESULT=3 ;;
esac

echo "Codigo evaluador: $THRESHOLD_RESULT" >> "$REPORT_DIR/metadata.txt"
echo "Resultado evaluado: $RESULT" >> "$REPORT_DIR/metadata.txt"
echo "Resultado final: $FINAL_RESULT" >> "$REPORT_DIR/metadata.txt"
echo "Fecha UTC final: $(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$REPORT_DIR/metadata.txt"

echo "Generando hashes SHA-256..."

if ! (
    cd "$REPORT_DIR" || exit 3

    FILES=(
        "passive-rules.tsv"
        "metadata.txt"
        "scan.log"
        "thresholds.log"
    )

    for FILE in zap-baseline.html zap-baseline.json zap.yaml; do

        if [ -f "$FILE" ]; then
            FILES+=("$FILE")
        fi

    done

    sha256sum "${FILES[@]}" > SHA256SUMS.txt || exit 3

    echo "=== VERIFICACION DE INTEGRIDAD ==="

    sha256sum --strict -c SHA256SUMS.txt
); then
    echo "ERROR: No se pudo verificar la integridad de evidencias."
    exit 3
fi

# ==================================================
# 7. EVALUACION DE UMBRALES
# ==================================================

echo "[7/7] Evaluando politica de seguridad..."

echo "=========================================="
echo "           RESULTADO FINAL DAST"
echo "=========================================="

case "$RESULT" in

    0)
        echo "ESTADO: APROBADO"
        echo "Escaneo completado sin reglas FAIL ni WARN."
        FINAL_RESULT=0
        ;;

    1)
        echo "ESTADO: BLOQUEADO"
        echo "Se detectaron reglas FAIL o hallazgos High."
        FINAL_RESULT=1
        ;;

    2)
        echo "ESTADO: APROBADO CON ADVERTENCIAS"
        echo "Se detectaron advertencias sin reglas FAIL."
        FINAL_RESULT=0
        ;;

    *)
        echo "ESTADO: ERROR DE EJECUCION"
        echo "El analisis no se completo correctamente."
        FINAL_RESULT=3
        ;;

esac

echo "Codigo original ZAP: $ZAP_RESULT"
echo "Codigo final del script: $FINAL_RESULT"
echo "Reportes: $REPORT_DIR"
echo "=========================================="

exit "$FINAL_RESULT"
