#!/usr/bin/env python3

import argparse
import sys

AUTHORIZED_TARGET = "http://juice-shop:3000"
AUTHORIZED_ENVIRONMENT = "staging-active"
AUTHORIZED_BRANCH = "refs/heads/main"


def main():

    parser = argparse.ArgumentParser(
        description="Validacion de alcance DAST activo"
    )

    parser.add_argument("--target", required=True)
    parser.add_argument("--environment", required=True)
    parser.add_argument("--ref", required=True)

    args = parser.parse_args()

    print("=" * 50)
    print("VALIDACION DE ALCANCE DAST ACTIVO")
    print("=" * 50)

    errors = []

    if args.target != AUTHORIZED_TARGET:
        errors.append("Objetivo fuera del alcance permitido.")

    if args.environment != AUTHORIZED_ENVIRONMENT:
        errors.append("Entorno no autorizado.")

    if args.ref != AUTHORIZED_BRANCH:
        errors.append("Rama no autorizada.")

    if errors:

        for error in errors:
            print("ERROR:", error)

        print("RESULTADO: ALCANCE RECHAZADO")
        print("Codigo de salida: 3")

        return 3

    print("Objetivo permitido:", AUTHORIZED_TARGET)
    print("Entorno permitido:", AUTHORIZED_ENVIRONMENT)
    print("Rama permitida:", AUTHORIZED_BRANCH)

    print("RESULTADO: PARAMETROS DE ALCANCE VALIDOS")
    print("La autorizacion humana debe verificarse por separado.")
    print("Codigo de salida: 0")

    return 0


if __name__ == "__main__":
    sys.exit(main())
