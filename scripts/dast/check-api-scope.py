#!/usr/bin/env python3

import json
import sys
import yaml
from pathlib import Path

if len(sys.argv) != 3:
    print("Uso: check-api-scope.py <origen.yaml> <destino.json>")
    sys.exit(3)

source = Path(sys.argv[1])
destination = Path(sys.argv[2])

EXPECTED = {
    "openapi": "3.0.0",
    "info": {
        "title": "Juice Shop API (Solo Lectura)",
        "version": "1.0.0",
        "license": {"name": "MIT"}
    },
    "servers": [
        {"url": "http://app:3000"}
    ],
    "security": [
        {"bearerAuth": []}
    ],
    "paths": {
        "/api/Products": {
            "get": {
                "summary": "Lista los productos",
                "operationId": "getProducts",
                "responses": {
                    "200": {"description": "OK"},
                    "401": {"description": "No autorizado"}
                }
            }
        }
    },
    "components": {
        "securitySchemes": {
            "bearerAuth": {
                "type": "http",
                "scheme": "bearer",
                "bearerFormat": "JWT"
            }
        }
    }
}

print("==========================================")
print("       VALIDACION DE ALCANCE API")
print("==========================================")

try:
    data = yaml.safe_load(
        source.read_text(encoding="utf-8")
    )

    if data != EXPECTED:
        raise ValueError(
            "La especificacion difiere del alcance revisado."
        )

    data["servers"] = [
        {"url": "http://juice-shop:3000"}
    ]

    destination.write_text(
        json.dumps(data, indent=2),
        encoding="utf-8"
    )

except (OSError, ValueError, TypeError, yaml.YAMLError) as error:
    print(f"ERROR: {error}")
    print("RESULTADO: BLOQUEADO")
    sys.exit(3)

print("Servidor original: http://app:3000")
print("Servidor DAST: http://juice-shop:3000")
print("Operacion autorizada: GET /api/Products")
print("Operaciones de escritura: Ninguna")
print("Autenticacion declarada: Bearer JWT")
print(f"Especificacion generada: {destination}")
print("RESULTADO: ALCANCE VALIDADO")

sys.exit(0)
