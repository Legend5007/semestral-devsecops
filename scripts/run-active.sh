#!/usr/bin/env bash

set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"

cd "$ROOT"

REPORT_DIR="${DAST_ACTIVE_REPORT_DIR:-$ROOT/reports/dast-active}"

mkdir -p "$REPORT_DIR"

PLAN="$ROOT/security/zap/active-plan-candidate.yaml"

AUTH="$ROOT/security/zap/active-authorization.json"

APP_IMAGE="bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd"

ZAP_IMAGE="ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c"

echo "PREVENTIVE" > "$REPORT_DIR/execution-mode.txt"

block() {
    echo "ESTADO: BLOQUEADO"
    echo "Motivo: $1"
    echo "Escaner ejecutado: No"
    exit 3
}

echo "===== DAST ACTIVO CONTROLADO ====="
echo "Fecha UTC: $(date -u +%FT%TZ)"
echo "Commit: $(git rev-parse HEAD)"

[[ "${GITHUB_ACTIONS:-false}" == "true" ]] ||
    block "Fuera del workflow protegido."

[[ "${GITHUB_EVENT_NAME:-}" == "workflow_dispatch" ]] ||
    block "Evento no autorizado."

[[ "${GITHUB_REF:-}" == "refs/heads/main" ]] ||
    block "Rama no autorizada."

[[ "${GITHUB_REPOSITORY:-}" == "Legend5007/semestral-devsecops" ]] ||
    block "Repositorio incorrecto."

[[ "${GITHUB_SHA:-}" == "$(git rev-parse HEAD)" ]] ||
    block "Commit incorrecto."

python3 scripts/dast/check-active-scope.py \
    --target="${REQUESTED_TARGET:-}" \
    --environment="${DAST_ACTIVE_ENVIRONMENT:-}" \
    --ref="${GITHUB_REF:-}" ||
    block "Alcance rechazado."

(
    cd security/zap
    sha256sum --strict -c active-plan-candidate.sha256
) || block "Integridad del plan incorrecta."

[[ -s "$AUTH" ]] ||
    block "No existe autorizacion formal vigente."

python3 - "$AUTH" "$PLAN" <<'PY' ||
import sys
import json
import hashlib
from pathlib import Path
from datetime import datetime, timezone, timedelta

try:
    authorization = json.loads(
        Path(sys.argv[1]).read_text()
    )

    plan_hash = hashlib.sha256(
        Path(sys.argv[2]).read_bytes()
    ).hexdigest()

    if authorization["status"] != "approved":
        raise ValueError("Autorizacion no aprobada")

    if authorization["target"] != "http://juice-shop:3000":
        raise ValueError("Objetivo incorrecto")

    if authorization["plan_sha256"] != plan_hash:
        raise ValueError("Plan diferente del autorizado")

    if authorization["allowed_ids"] != [10104]:
        raise ValueError("Reglas incorrectas")

    start = datetime.strptime(
        authorization["start_utc"], "%Y-%m-%dT%H:%M:%SZ"
    ).replace(tzinfo=timezone.utc)

    end = datetime.strptime(
        authorization["end_utc"], "%Y-%m-%dT%H:%M:%SZ"
    ).replace(tzinfo=timezone.utc)

    now = datetime.now(timezone.utc)

    if not start <= now or now + timedelta(seconds=600) > end:
        raise ValueError("Ventana de ejecucion insuficiente")

    approvals = authorization["approvals"]

    if set(approvals) != {
        "Legend5007", "Demoncat507", "Kerox08"
    }:
        raise ValueError("Referencias de aprobacion incompletas")

    for reference in approvals.values():
        if not isinstance(reference, str) or not reference.startswith(
            "https://github.com/Legend5007/semestral-devsecops/"
        ):
            raise ValueError("Referencia de aprobacion incorrecta")

except (OSError, ValueError, KeyError, TypeError) as error:
    print(f"ERROR: {error}")
    sys.exit(3)

print("PASS: Registro de autorizacion y ventana validados")
PY
    block "Autorizacion invalida."

cp "$AUTH" "$REPORT_DIR/authorization.json"
cp "$PLAN" "$REPORT_DIR/active-plan.yaml"

echo "AUTHORIZED" > "$REPORT_DIR/execution-mode.txt"

echo "[1/5] Preparando imagenes fijadas..."

docker pull "$APP_IMAGE"
docker pull "$ZAP_IMAGE"

echo "[2/5] Preparando laboratorio..."

bash scripts/dast/prepare-active-lab.sh \
    2>&1 | tee "$REPORT_DIR/lab-preparation.log"

TOKEN="${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}"

ZAP="zap-active-${TOKEN}"

echo "[3/5] Verificando disponibilidad..."

timeout 80s docker exec -i "$ZAP" python3 - \
    <<'PY' | tee "$REPORT_DIR/readiness.log"
import http.client
import time

deadline = time.monotonic() + 60

while time.monotonic() < deadline:
    connection = None

    try:
        connection = http.client.HTTPConnection(
            "juice-shop", 3000, timeout=3
        )

        connection.request("GET", "/")

        response = connection.getresponse()

        if response.status == 200:
            print("HTTP 200 - Aplicacion disponible")
            raise SystemExit(0)

    except (OSError, http.client.HTTPException):
        pass

    finally:
        if connection:
            connection.close()

    time.sleep(2)

raise SystemExit(3)
PY

echo "[4/5] Preparando plan validado..."

docker exec "$ZAP" mkdir -p /zap/wrk

docker exec "$ZAP" test -w /zap/wrk

docker cp "$PLAN" "$ZAP:/zap/wrk/active-plan.yaml"

python3 - "$AUTH" <<'PY'
import sys
import json
from pathlib import Path
from datetime import datetime, timezone, timedelta

authorization = json.loads(Path(sys.argv[1]).read_text())

end = datetime.strptime(
    authorization["end_utc"], "%Y-%m-%dT%H:%M:%SZ"
).replace(tzinfo=timezone.utc)

if datetime.now(timezone.utc) + timedelta(seconds=600) > end:
    print("ERROR: Ventana insuficiente antes del analisis")
    sys.exit(3)
PY

echo "[5/5] Ejecucion controlada..."

echo "SCAN_ATTEMPTED" > "$REPORT_DIR/execution-mode.txt"

set +e

timeout --kill-after=5s 610s \
    docker exec "$ZAP" \
    timeout --kill-after=10s 590s \
    /zap/zap.sh -cmd \
    -autorun /zap/wrk/active-plan.yaml \
    2>&1 | tee "$REPORT_DIR/scan.log"

STATUS=("${PIPESTATUS[@]}")

set -e

printf 'Codigo ZAP: %s\nCodigo tee: %s\n' \
    "${STATUS[0]}" "${STATUS[1]}" \
    > "$REPORT_DIR/zap-status.txt"

for FILE in zap-active.json zap-active.html
do
    if docker exec "$ZAP" test -s "/zap/wrk/$FILE"; then
        docker cp "$ZAP:/zap/wrk/$FILE" "$REPORT_DIR/$FILE"
    fi
done

if [[ "${STATUS[0]}" -ne 0 || "${STATUS[1]}" -ne 0 ]]; then
    echo "ERROR: Ejecucion ZAP incompleta o con advertencias del plan."
    exit 3
fi

test -s "$REPORT_DIR/zap-active.json" || exit 3
test -s "$REPORT_DIR/zap-active.html" || exit 3

grep -q 'Job activeScan started' "$REPORT_DIR/scan.log" || exit 3
grep -q 'Job activeScan finished' "$REPORT_DIR/scan.log" || exit 3

echo "SCAN_COMPLETED" > "$REPORT_DIR/execution-mode.txt"

set +e

python3 scripts/dast/check-thresholds.py \
    "$REPORT_DIR/zap-active.json" \
    2>&1 | tee "$REPORT_DIR/thresholds.log"

STATUS=("${PIPESTATUS[@]}")

set -e

echo "Fecha UTC final: $(date -u +%FT%TZ)"

[[ "${STATUS[1]}" -eq 0 ]] || exit 3

case "${STATUS[0]}" in
    0) exit 0 ;;
    1) exit 1 ;;
    *) exit 3 ;;
esac
