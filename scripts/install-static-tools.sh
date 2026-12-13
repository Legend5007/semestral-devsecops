#!/usr/bin/env bash
set -euo pipefail
python3 -m venv "$RUNNER_TEMP/static-venv"
"$RUNNER_TEMP/static-venv/bin/pip" install --require-hashes -r security/static-tools/requirements.txt
npm ci --prefix security/static-tools --ignore-scripts
mkdir -p "$RUNNER_TEMP/static-bin"
asset=gitleaks_8.24.3_linux_x64.tar.gz
url=https://github.com/gitleaks/gitleaks/releases/download/v8.24.3
lock="$PWD/security/static-tools/gitleaks.sha256"
(cd "$RUNNER_TEMP" && curl -fsSL "$url/$asset" -o "$asset" && \
 sha256sum --strict -c "$lock" && \
 tar -xzf "$asset" -C static-bin gitleaks)
export PATH="$RUNNER_TEMP/static-venv/bin:$PATH"
export PATH="$PWD/security/static-tools/node_modules/.bin:$PATH"
export PATH="$RUNNER_TEMP/static-bin:$PATH"
command -v semgrep; gitleaks version; redocly --version
printf '%s\n' "$RUNNER_TEMP/static-venv/bin" \
 "$PWD/security/static-tools/node_modules/.bin" \
 "$RUNNER_TEMP/static-bin" >> "$GITHUB_PATH"
