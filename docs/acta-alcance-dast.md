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
- Red Docker interna del DAST activo: devsecops-active-${token}.
- Contenedor de aplicación: juice-shop-active-${token}.
- Contenedor del escáner: zap-active-${token}.
- Alias interno de la aplicación previsto: juice-shop.
- Token de ejecución: ${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT}.
- Etiqueta obligatoria: devsecops.owner.
- Valor de propiedad: ${GITHUB_REPOSITORY}:${GITHUB_RUN_ID}:${GITHUB_RUN_ATTEMPT}.
- Los recursos del DAST activo serán exclusivos de cada ejecución.
- Los laboratorios pasivos y de remediación quedan fuera de la limpieza activa.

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

Las siguientes condiciones son propuestas pendientes de aprobación:

- Duración máxima del análisis activo: 10 minutos.
- Duración máxima del trabajo protegido: 25 minutos.
- Validación previa de alcance: máximo 5 minutos.
- Objetivo exclusivo: http://juice-shop:3000.
- Prohibición de conexiones hacia sistemas externos.
- Prohibición de pruebas de denegación de servicio.
- Prohibición de utilizar datos personales o credenciales reales.
- Revisión y aprobación previa de las reglas del escáner.
- Interrupción ante desviaciones de alcance.
- Interrupción ante fallos de aislamiento o errores técnicos.
- Limpieza obligatoria de los recursos propios de cada ejecución.
- Generación de evidencias incluso ante resultados fallidos.
- Aprobación humana independiente para cada ejecución.
- Bloqueo obligatorio si no existe autorización formal vigente.

La implementación definitiva deberá verificar estos controles
antes de permitir cualquier análisis activo.

La ventana de ejecución y las reglas permitidas deberán ser
acordadas expresamente por los tres integrantes.

## Aprobaciones

- I1: Pendiente.
- I2: Pendiente.
- I3: Pendiente.
