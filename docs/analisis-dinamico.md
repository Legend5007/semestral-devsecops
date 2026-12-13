# Análisis dinámico de seguridad (DAST)

## Responsable

Integrante 3 (I3).

## Entorno de laboratorio

- Windows con WSL 2.
- Ubuntu 24.04 LTS.
- Docker Desktop.
- ZAP 2.17.1.
- OWASP Juice Shop.
- Red Docker interna devsecops-lab.

## Alcance

Aplicación local de laboratorio:

http://juice-shop:3000

No se incluyen sistemas externos ni entornos de producción.

## Primer escaneo pasivo manual

- URLs exploradas: 116.
- Reglas PASS: 59.
- Reglas WARN: 2.
- Reglas FAIL: 0.

## Escaneo pasivo automatizado

- Reglas PASS: 59.
- Reglas WARN: 3.
- Reglas FAIL: 0.

## Hallazgos preliminares

| ID | Hallazgo | Clasificación preliminar |
|---|---|---|
| 10038 | Content Security Policy Header Not Set | OWASP A05:2021 |
| 10098 | Cross-Domain Misconfiguration | OWASP A05:2021 |
| 10109 | Modern Web Application | Informativo |

Los hallazgos requieren validación antes de considerarse
vulnerabilidades confirmadas.

## Evidencias

- Reportes HTML y JSON.
- Registro de ejecución.
- Metadatos y fecha UTC.
- Digest de la imagen del escáner.
- Archivos SHA-256.

## Limitaciones

El análisis pasivo no garantiza la detección de todas
las vulnerabilidades de la aplicación.

Las ejecuciones realizadas hasta el momento corresponden
al laboratorio local y no a GitHub Actions.

## Próximas actividades

- Integración del DAST pasivo con GitHub Actions.
- Validación de hallazgos.
- Análisis de API mediante OpenAPI.
- Escaneo activo con aprobación humana.
- Matrices OWASP Web y API.
- Remediación y re-escaneo.
