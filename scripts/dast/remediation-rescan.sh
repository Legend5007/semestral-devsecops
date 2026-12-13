#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"
ZAP_IMAGE='ghcr.io/zaproxy/zaproxy@sha256:d0fa70b1d435b883ed66ab97f8b50a5406dc75e9fbaeef80a8884293c8f9437c'
APP_IMAGE='bkimminich/juice-shop@sha256:4ad6595d7d2163136f8e54aaf6a38dea37aa1d470f46cd4da1160e659f6ccccd'
TARGET='http://juice-shop:3000'
OUTPUT_ROOT="${DAST_RESCAN_ROOT:-$REPO_ROOT/reports/dast-remediation}"
mkdir -p "$OUTPUT_ROOT"
REPORT_DIR="$(mktemp -d "$OUTPUT_ROOT/rescan-$(date -u +%Y%m%dT%H%M%SZ)-XXXXXX")"
REPORT_DIR="$(realpath "$REPORT_DIR")"
TOKEN="$(basename "$REPORT_DIR")"
HARDENED="juice-shop-hardened:$TOKEN"
CONTAINERS=()
NETWORKS=()
POLICY_BLOCK=0

finish() {
    local result=$? cleanup=0 id
    trap - EXIT
    set +e
    for id in "${CONTAINERS[@]}"; do
        docker rm -f "$id" >> "$REPORT_DIR/cleanup.log" 2>&1 || cleanup=1
    done
    for id in "${NETWORKS[@]}"; do
        docker network rm "$id" >> "$REPORT_DIR/cleanup.log" 2>&1 || cleanup=1
    done
    if [ "$cleanup" -ne 0 ]; then result=3; fi
    if [ "$result" -ne 0 ]; then
        if [ "$POLICY_BLOCK" -eq 1 ] && [ "$cleanup" -eq 0 ]; then result=1; else result=3; fi
    fi
    {
        echo "Fecha UTC final: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        echo "Limpieza contenedores y redes: $cleanup"
        echo "Resultado final: $result"
    } >> "$REPORT_DIR/metadata.txt"
    (
        set -e -o pipefail
        cd "$REPORT_DIR" || exit 3
        find . -type d -name zap-work -prune -o -type f ! -name SHA256SUMS.txt -print0 |
            sort -z | xargs -0 sha256sum > SHA256SUMS.txt || exit 3
        sha256sum --strict -c SHA256SUMS.txt
    ) || result=3
    echo "Evidencias: $REPORT_DIR"
    exit "$result"
}
trap finish EXIT

{
    echo "Fecha UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "Tipo: Comparacion DAST pasiva Web y API"
    echo "Version ZAP: 2.17.1"
    echo "Imagen ZAP: $ZAP_IMAGE"
    echo "Imagen base: $APP_IMAGE"
    echo "Objetivo interno: $TARGET"
    echo "Commit: $(git rev-parse HEAD)"
    echo "Run ID: ${GITHUB_RUN_ID:-local}"
    echo "URL: ${GITHUB_SERVER_URL:-local}/${GITHUB_REPOSITORY:-local}/actions/runs/${GITHUB_RUN_ID:-local}"
} > "$REPORT_DIR/metadata.txt"
: > "$REPORT_DIR/cleanup.log"

docker image inspect "$APP_IMAGE" >/dev/null
docker image inspect "$ZAP_IMAGE" >/dev/null
python3 -c 'import yaml'
cp security/openapi.yaml "$REPORT_DIR/openapi-source.yaml"
cp security/zap/{passive-rules.tsv,api-passive-rules.tsv} "$REPORT_DIR/"
cp remediation/juice-shop/{Dockerfile,hardening.js,csp-script-hashes.json} "$REPORT_DIR/"
python3 scripts/dast/check-api-scope.py "$REPORT_DIR/openapi-source.yaml" \
    "$REPORT_DIR/openapi-runtime.json" > "$REPORT_DIR/scope-validation.log" 2>&1 || exit 3

docker build --network none --pull=false -t "$HARDENED" remediation/juice-shop \
    > "$REPORT_DIR/build.log" 2>&1 || { cat "$REPORT_DIR/build.log"; exit 3; }

scan_variant() {
    local variant="$1" image="$2" network app expected actual dir work mode rc threshold
    dir="$REPORT_DIR/$variant"
    mkdir "$dir"
    network="$(docker network create --internal "${TOKEN}-${variant}")" || return 3
    NETWORKS+=("$network")
    test "$(docker network inspect "$network" --format '{{.Internal}}')" = true || return 3
    expected="$(docker image inspect "$image" --format '{{.Id}}')" || return 3
    app="$(docker run -d --name "${TOKEN}-app-${variant}" --network "$network" \
        --network-alias juice-shop --cap-drop ALL --security-opt no-new-privileges:true \
        --pull never "$image")" || return 3
    CONTAINERS+=("$app")
    actual="$(docker inspect "$app" --format '{{.Image}}')" || return 3
    test "$actual" = "$expected" || return 3
    test "$(docker inspect "$app" --format '{{len .NetworkSettings.Networks}}')" = 1 || return 3
    test -z "$(docker port "$app")" || return 3
    docker inspect "$app" --format 'Imagen: {{.Image}}; Usuario: {{.Config.User}}; Privilegiado: {{.HostConfig.Privileged}}; CapDrop: {{json .HostConfig.CapDrop}}; SecurityOpt: {{json .HostConfig.SecurityOpt}}' > "$dir/container.txt"
    test "$(docker inspect "$app" --format '{{.Config.User}}')" = 65532 || return 3
    docker run --rm -i --network "$network" --cap-drop ALL \
        --security-opt no-new-privileges:true --pull never --entrypoint python3 \
        "$ZAP_IMAGE" -u - < scripts/dast/remediation-headers.py \
        > "$dir/headers.json" 2> "$dir/headers-errors.log" || return 3
    work="$dir/zap-work"
    mkdir "$work"
    chgrp "$(id -g)" "$work"
    chmod 770 "$work"
    cp "$REPORT_DIR/"{passive-rules.tsv,api-passive-rules.tsv,openapi-runtime.json} "$work/"
    for mode in web api; do
        local args=()
        if [ "$mode" = web ]; then
            args=(zap-baseline.py -t "$TARGET" -m 2 -T 10 -c passive-rules.tsv)
        else
            args=(zap-api-scan.py -t openapi-runtime.json -f openapi -S -T 10 -c api-passive-rules.tsv)
        fi
        rc=0
        docker run --rm --network "$network" --cap-drop ALL \
            --security-opt no-new-privileges:true --group-add "$(id -g)" \
            --pull never -e TZ=UTC -v "$work:/zap/wrk:rw" "$ZAP_IMAGE" \
            "${args[@]}" -r "$mode.html" -J "$mode.json" \
            > "$dir/$mode.log" 2>&1 || rc=$?
        cat "$dir/$mode.log"
        echo "$variant $mode Codigo ZAP: $rc" >> "$REPORT_DIR/metadata.txt"
        for file in "$mode.html" "$mode.json"; do
            test -s "$work/$file" || return 3
            cp "$work/$file" "$dir/$file" || return 3
        done
        threshold=0
        python3 scripts/dast/check-thresholds.py "$dir/$mode.json" \
            > "$dir/$mode-thresholds.log" 2>&1 || threshold=$?
        cat "$dir/$mode-thresholds.log"
        echo "$variant $mode Codigo evaluador: $threshold" >> "$REPORT_DIR/metadata.txt"
        case "$rc" in 0|1|2) ;; *) return 3 ;; esac
        case "$threshold" in 0|1) ;; *) return 3 ;; esac
        if [ "$rc" -eq 1 ] || [ "$threshold" -eq 1 ]; then POLICY_BLOCK=1; return 1; fi
    done
    # Preserve the generated automation plan if available, outside the writable mount.
    if [ -s "$work/zap.yaml" ]; then cp "$work/zap.yaml" "$dir/zap.yaml"; fi
}

scan_variant original "$APP_IMAGE"
scan_variant remediated "$HARDENED"
compare_rc=0
python3 scripts/dast/compare-remediation.py "$REPORT_DIR" > "$REPORT_DIR/comparison.log" 2>&1 || compare_rc=$?
cat "$REPORT_DIR/comparison.log"
if [ "$compare_rc" -eq 1 ]; then POLICY_BLOCK=1; fi
exit "$compare_rc"
