#!/bin/bash
set -euo pipefail
echo "Limpiando entorno de staging..."
# Borra el contenedor y la red si existen (ignora el error si no existen)
docker rm -f app 2>/dev/null || true
docker network rm lab-ci 2>/dev/null || true
echo "✅ Limpieza completada."
