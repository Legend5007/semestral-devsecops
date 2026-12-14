#!/usr/bin/env bash

set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"

: "${GITHUB_RUN_ID:?Falta identificador}"
: "${GITHUB_RUN_ATTEMPT:?Falta intento}"
: "${GITHUB_REPOSITORY:?Falta repositorio}"

[[ "$GITHUB_RUN_ID" =~ ^[0-9]+$ ]]
[[ "$GITHUB_RUN_ATTEMPT" =~ ^[0-9]+$ ]]

TOKEN="${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}"
OWNER="${GITHUB_REPOSITORY}:${GITHUB_RUN_ID}:${GITHUB_RUN_ATTEMPT}"

NETWORK="devsecops-active-${TOKEN}"
APP="juice-shop-active-${TOKEN}"
ZAP="zap-active-${TOKEN}"

APP_IMAGE="bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd"

ZAP_IMAGE="ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c"

echo "===== PREPARACION DEL LABORATORIO ====="
echo "Fecha UTC: $(date -u +%FT%TZ)"
echo "Token: $TOKEN"
echo "Propietario: $OWNER"

echo "[1/6] Validando configuracion..."

python3 "$ROOT/scripts/dast/check-active-policy.py" \
    "$ROOT/security/zap/active-policy.json"

echo "[2/6] Verificando Docker e imagenes..."

docker info >/dev/null

docker image inspect "$APP_IMAGE" >/dev/null
docker image inspect "$ZAP_IMAGE" >/dev/null

echo "[3/6] Creando red interna..."

docker network create \
    --internal \
    --label "devsecops.owner=$OWNER" \
    "$NETWORK"

echo "[4/6] Creando aplicacion..."

docker create \
    --pull=never \
    --name "$APP" \
    --network "$NETWORK" \
    --network-alias juice-shop \
    --label "devsecops.owner=$OWNER" \
    --cap-drop ALL \
    --security-opt no-new-privileges=true \
    "$APP_IMAGE"

echo "[5/6] Preparando contenedor ZAP..."

docker create \
    --pull=never \
    --name "$ZAP" \
    --network "$NETWORK" \
    --label "devsecops.owner=$OWNER" \
    --cap-drop ALL \
    --security-opt no-new-privileges=true \
    --entrypoint python3 \
    "$ZAP_IMAGE" \
    -c 'import time; time.sleep(1500)'

docker start "$APP"
docker start "$ZAP"

echo "[6/6] Verificando aislamiento real..."

python3 "$ROOT/scripts/dast/check-active-lab.py" \
    "$NETWORK" "$APP" "$ZAP" "$OWNER" \
    "$APP_IMAGE" "$ZAP_IMAGE"

echo "RESULTADO: LABORATORIO PREPARADO"
echo "Escaner ejecutado: No"
