#!/usr/bin/env python3

import json
import sys
from pathlib import Path

AUTHORIZED_TARGET = "http://juice-shop:3000"

if len(sys.argv) != 2:
    print("Uso: check-thresholds.py <reporte.json>")
    sys.exit(3)

report = Path(sys.argv[1])

print("==========================================")
print("     EVALUACION DE UMBRALES DAST - I3")
print("==========================================")
print(f"Reporte: {report}")
print(f"Objetivo autorizado: {AUTHORIZED_TARGET}")

try:
    data = json.loads(report.read_text(encoding="utf-8"))

    sites = data["site"]

    if not isinstance(sites, list) or not sites:
        raise ValueError("Reporte sin sitios analizados")

    counts = {
        0: 0,
        1: 0,
        2: 0,
        3: 0
    }

    high_alerts = []

    for site in sites:

        target = site["@name"]

        if target != AUTHORIZED_TARGET:
            raise ValueError(
                f"Sitio fuera del alcance autorizado: {target}"
            )

        alerts = site["alerts"]

        if not isinstance(alerts, list):
            raise ValueError("Formato de alertas invalido")

        for alert in alerts:

            raw_risk = alert["riskcode"]

            # ZAP utiliza cadenas numericas; admitir tambien enteros exactos.
            # No convertir booleanos, decimales ni otros formatos ambiguos.
            if type(raw_risk) is int:
                risk = raw_risk
            elif isinstance(raw_risk, str) and raw_risk in {"0", "1", "2", "3"}:
                risk = int(raw_risk)
            else:
                raise ValueError("Formato de riskcode invalido")

            if risk not in counts:
                raise ValueError(
                    f"Nivel de riesgo desconocido: {risk}"
                )

            counts[risk] += 1

            if risk == 3:
                high_alerts.append({
                    "id": alert.get("pluginid", "N/A"),
                    "name": alert.get("alert", "Desconocido")
                })

except (OSError, ValueError, KeyError, TypeError,
        AttributeError, OverflowError) as error:

    print(f"ERROR TECNICO: {error}")
    print("RESULTADO: BLOQUEADO")
    sys.exit(3)

print("------------------------------------------")
print("RESUMEN DE HALLAZGOS")
print("------------------------------------------")
print(f"Informational: {counts[0]}")
print(f"Low:           {counts[1]}")
print(f"Medium:        {counts[2]}")
print(f"High:          {counts[3]}")
print(f"Total:         {sum(counts.values())}")
print("------------------------------------------")

if high_alerts:

    print("RESULTADO: BLOQUEADO")
    print("Motivo: Hallazgos de riesgo High.")

    for alert in high_alerts:
        print(f"HIGH [{alert['id']}]: {alert['name']}")

    print("Codigo de salida: 1")
    sys.exit(1)

if counts[1] or counts[2]:

    print("RESULTADO: APROBADO CON ADVERTENCIAS")

else:

    print("RESULTADO: APROBADO")

print("No se encontraron alertas de riesgo High.")
print("Codigo de salida: 0")
sys.exit(0)
