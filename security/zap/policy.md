# Politica de seguridad DAST - I3

## Analisis pasivo

- Ejecucion automatica en Pull Requests hacia main.
- Bloqueo ante hallazgos de riesgo High.
- Bloqueo ante cualquier regla configurada como FAIL.
- Los riesgos Medium y Low generan advertencias.
- Los hallazgos informativos se registran.
- Los errores tecnicos bloquean el pipeline.
- La ausencia de reportes bloquea el pipeline.

## Alcance autorizado

- Aplicacion: OWASP Juice Shop.
- Objetivo: http://juice-shop:3000.
- Red interna Docker: devsecops-lab.
- No se permiten objetivos externos ni produccion.

## Analisis activo

- Requiere aprobacion humana previa y registrada.
- Exclusivamente en un entorno autorizado.
- No se ejecuta automaticamente en Pull Requests.

## Evidencias

- Reportes HTML y JSON.
- Configuracion de reglas.
- Registro de ejecucion.
- Fecha y hora UTC.
- Version y digest de herramientas.
- URL de GitHub Actions.
- Verificacion SHA-256.

## Retencion

- Artefactos de GitHub Actions: 30 dias.

## Estado

Politica propuesta por I3, pendiente de aprobacion
definitiva por el equipo.
