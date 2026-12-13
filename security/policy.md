# Política de umbrales — Análisis estático (I2)

## Semgrep (SAST)
- Bloquea el PR si hay al menos un hallazgo de severidad ERROR.
- Los hallazgos WARNING e INFO se reportan pero NO bloquean.
- Reglas locales versionadas en security/semgrep-rules/ (commit fijado en tools.lock).
- Prohibido --config=auto o configuraciones remotas cambiantes.

## Gitleaks (secretos)
- Bloquea el PR si detecta cualquier secreto (sin excepciones).
- Escaneo por rango BASE_SHA..HEAD_SHA del evento pull_request.
- No se introducen secretos reales para "demostrar" el bloqueo.

## Redocly CLI (OpenAPI)
- Bloquea el PR ante cualquier error de lint (sintaxis, falta de security en rutas).
- Los warnings se reportan pero NO bloquean.
- security/openapi.yaml contiene SOLO rutas de lectura (GET/HEAD)
  autorizadas en el acta de alcance.

## Criterio de fallo técnico
Si una herramienta no puede ejecutarse (binario ausente, error de red,
reporte no generado), el pipeline falla con código distinto de 0 y 1,
y se trata como bloqueo.
