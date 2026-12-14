#!/usr/bin/env python3

import sys
import yaml
from pathlib import Path


def require(condition, message):
    if not condition:
        raise ValueError(message)


def main():

    if len(sys.argv) != 2:
        print("Uso: check-active-plan.py <plan.yaml>")
        return 3

    try:

        plan = yaml.safe_load(
            Path(sys.argv[1]).read_text(encoding="utf-8")
        )

        contexts = plan["env"]["contexts"]

        require(
            len(contexts) == 1,
            "Cantidad de contextos incorrecta"
        )

        require(
            contexts[0]["urls"] == [
                "http://juice-shop:3000"
            ],
            "Objetivo no autorizado"
        )

        require(
            contexts[0]["includePaths"] == [
                r"http://juice-shop:3000/.*"
            ],
            "Patron de alcance incorrecto"
        )

        jobs = plan["jobs"]

        require(
            [job["type"] for job in jobs] == [
                "activeScan-policy",
                "activeScan",
                "passiveScan-wait",
                "report",
                "report"
            ],
            "Trabajos no reconocidos"
        )

        policy = jobs[0]["policyDefinition"]

        require(
            policy["defaultThreshold"] == "Off",
            "Reglas habilitadas por defecto"
        )

        require(
            policy["rules"] == [],
            "Reglas activas no autorizadas"
        )

        require(
            all(job.get("enabled") is False
                for job in jobs[1:]),
            "Trabajo habilitado durante desarrollo"
        )

        require(
            jobs[1]["parameters"]["maxScanDurationInMins"] == 10,
            "Duracion incorrecta"
        )

        require(
            jobs[1]["parameters"]["threadPerHost"] == 1,
            "Cantidad de hilos incorrecta"
        )

    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        IndexError,
        yaml.YAMLError
    ) as error:

        print(f"ERROR: {error}")
        print("RESULTADO: PLAN BLOQUEADO")
        return 3

    print("PASS: Objetivo interno")
    print("PASS: Trabajos reconocidos")
    print("PASS: Denegacion de reglas")
    print("PASS: Escaneo deshabilitado")
    print("PASS: Limites configurados")
    print("RESULTADO: PLAN DE DESARROLLO VALIDO")

    return 0


if __name__ == "__main__":
    sys.exit(main())
