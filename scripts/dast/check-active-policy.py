#!/usr/bin/env python3

import json
import sys
from pathlib import Path

EXPECTED_LIMITS = {
    "scan_seconds": 600,
    "job_seconds": 1500,
    "preflight_seconds": 300
}

EXPECTED_ISOLATION = {
    "internal_network": True,
    "published_ports": False,
    "privileged": False,
    "external_targets": False,
    "real_credentials": False,
    "denial_of_service": False
}

EXPECTED_THRESHOLDS = {
    "high": "BLOCK",
    "medium": "WARN",
    "low": "WARN",
    "informational": "RECORD",
    "technical_error": "BLOCK",
    "incomplete_evidence": "BLOCK",
    "cleanup_failure": "BLOCK"
}


def reject_duplicates(pairs):
    result = {}

    for key, value in pairs:
        if key in result:
            raise ValueError(
                f"Clave JSON duplicada: {key}"
            )
        result[key] = value

    return result


def require(condition, message):
    if not condition:
        raise ValueError(message)


def main():
    if len(sys.argv) != 2:
        print("Uso: check-active-policy.py <policy.json>")
        return 3

    try:
        policy = json.loads(
            Path(sys.argv[1]).read_text(encoding="utf-8"),
            object_pairs_hook=reject_duplicates
        )

        require(
            isinstance(policy, dict),
            "Formato de politica invalido"
        )

        require(
            type(policy["schema_version"]) is int
            and policy["schema_version"] == 1,
            "Version de esquema invalida"
        )

        require(
            policy["status"] == "development",
            "Estado de politica no reconocido"
        )

        require(
            policy["application"] == "OWASP Juice Shop",
            "Aplicacion fuera del alcance"
        )

        require(
            policy["application_version"] == "20.5.0",
            "Version de aplicacion no autorizada"
        )

        require(
            policy["target"] == "http://juice-shop:3000",
            "Objetivo fuera del alcance"
        )

        require(
            policy["environment"] == "staging-active",
            "Entorno incorrecto"
        )

        require(
            policy["ref"] == "refs/heads/main",
            "Rama incorrecta"
        )

        limits = policy["limits"]

        require(
            isinstance(limits, dict)
            and limits == EXPECTED_LIMITS
            and all(type(v) is int for v in limits.values()),
            "Limites operativos incorrectos"
        )

        isolation = policy["isolation"]

        require(
            isinstance(isolation, dict)
            and isolation == EXPECTED_ISOLATION
            and all(type(v) is bool for v in isolation.values()),
            "Controles de aislamiento incorrectos"
        )

        require(
            policy["thresholds"] == EXPECTED_THRESHOLDS,
            "Umbrales de seguridad modificados"
        )

        rules = policy["rules"]

        require(
            rules == {
                "default": "DENY",
                "allowed_ids": []
            },
            "Politica de desarrollo debe denegar reglas"
        )

    except (
        OSError,
        ValueError,
        KeyError,
        TypeError
    ) as error:

        print(f"ERROR: {error}")
        print("RESULTADO: POLITICA RECHAZADA")
        return 3

    print("Aplicacion: OWASP Juice Shop 20.5.0")
    print("Objetivo: http://juice-shop:3000")
    print("Entorno: staging-active")
    print("Duracion maxima: 600 segundos")
    print("Aislamiento: VALIDADO EN CONFIGURACION")
    print("Umbrales: VALIDOS")
    print("Reglas: DENEGACION POR DEFECTO")
    print("RESULTADO: CONFIGURACION DE DESARROLLO VALIDA")
    print("Escaneo habilitado: No")

    return 0


if __name__ == "__main__":
    sys.exit(main())
