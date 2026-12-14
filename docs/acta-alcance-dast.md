# Acta de alcance del análisis dinámico

## Proyecto

Proyecto semestral DevSecOps.

## Responsables

- I1: Jeremy Ramos - Infraestructura y CI/CD.
- I2: Brayan Ortega - Análisis estático.
- I3: Iker Forbes - Análisis dinámico.

## Estado de autorización

PENDIENTE DE APROBACIÓN DEL EQUIPO.

Este documento no constituye una autorización
de ejecución hasta completar su revisión.

## Activo propuesto

- Aplicación: OWASP Juice Shop 20.5.0.
- Entorno: laboratorio académico desechable.
- Environment GitHub: staging-active.
- Rama autorizada: main.
- Objetivo: http://juice-shop:3000.
- Red Docker interna: devsecops-lab.

## Actividades propuestas

- Análisis pasivo Web.
- Análisis pasivo API según OpenAPI.
- Análisis activo controlado, previa aprobación.
- Validación de configuraciones de seguridad.
- Remediación y re-escaneo.

## Exclusiones

- Sistemas de producción.
- Direcciones IP y dominios externos.
- Aplicaciones de terceros.
- Datos personales reales.
- Pruebas de denegación de servicio.
- Persistencia fuera del laboratorio.
- Acceso a sistemas ajenos al proyecto.

## Controles obligatorios

- Red Docker interna.
- Sin puertos publicados.
- Imágenes fijadas por digest.
- Contenedores no privilegiados.
- Aprobación humana independiente.
- Validación previa del alcance.
- Bloqueo ante objetivos no autorizados.
- Limpieza del laboratorio al finalizar.

## Evidencias requeridas

- Fecha y hora UTC.
- Commit analizado.
- Versión y digest de herramientas.
- URL de ejecución.
- Registro de aprobación o rechazo.
- Reportes HTML y JSON.
- Registro de ejecución.
- Manifiesto SHA-256.

## Ventana autorizada

Pendiente de acordar.

## Límites del análisis activo

Pendientes de acordar: duración máxima,
reglas permitidas y condiciones de interrupción.

## Aprobaciones

- I1: Pendiente.
- I2: Pendiente.
- I3: Pendiente.

