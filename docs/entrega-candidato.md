# Entrega

## 1. Modalidad y alcance

- Track(s) trabajados: AWS
- Supuestos:
  - Prorizar seguridad, disponibilidad y operacion
  - Secretos y credenciales en secret manager
  - Arquitectura incremental

## 2. Estrategia de arquitectura

- AWS + EKS, se considerará el despliegue multi-AZ para servicios criticos
- Ambientes: `dev/staging/prod` - se considerará 1 por lo menos 1 clúster para ambientes no prod
- Kubernetes: (Namespace : servicio)
  -  `payments`: `payments-api` 
  -  `risk`: `risk-worker` 
  -  `ops`: `ops-portal`
  -  `platform`: ingress controller, observabilidad, external-secrets, política

- Considerar
  - `payments-api` -> Ingress público con TLS y WAF
  - `ops-portal` -> Ingress interno
  - `NetworkPolicy` -> namespace/servicio.

- Patrón por servicio:
  - `payments-api`: Deployment con mínimo 2 réplicas en prod, HPA, PDB, readiness/liveness/startup probes y recursos
  - `risk-worker`: Deployment con escalado por métrica de cola (lag/depth), procesamiento y reintentos controlados
  - `reconciliation-job`: CronJob nocturno con control de concurrencia, timeouts y estrategia de reintento
  - `ops-portal`: `Deployment` interno con RBAC con autenticación

- Datos y mensajería:
  - Base de datos en RDS PostgreSQL (Multi-AZ, cifrado, backups automáticos)
  - Cola para desacoplar payments-api y risk-worker

- Seguridad:
  - Secretos en AWS Secret Manager
  - Cuentas de servicio por workload, principio de mínimo privilegio IAM
  - Policies para bloquear imágenes latest, pods privilegiados y contenedores root

- SLO/SLA:
  - Objetivo API 99.9% mensual: mínimo 2 réplicas, despliegue gradual y evitar indisponibilidad durante cambios.
  - RPO 5 min: backups de logs/transacciones
  - RTO 30 min: runbook de recuperación, restauración automatizada y despliegue con iac

- Auditoría y trazabilidad:
  - Infraestructura y despliegues gestionados por IaC y pipeline documentado
  - Logs estructurados y trazas

- Trade-offs:
  - No se propone service mesh inicialmente para no elevar complejidad operativa (considerando el equipo de 1-2 DevOps)
  - Se prioriza seguridad básica, disponibilidad y observabilidad antes que optimizaciones avanzadas

## 3. Estrategia CI/CD

- Se usara github actions
- Staging : despliegue automatico con el merge del pr
- Producción : aprobación manual

- Consideraciones:
  - Si la latencia sube el despliegue se detiene y se hace rollback
  - Ningun secreto declarado en el repositorio ni visible en los logs
  - No se usaran imagenes con el tag de latest

- Stages:
  - checkout
  - test unitarios
  - analisis de calidad de codigo
  - analisis de seguridad
  - build de imagen y asignacion del tag
  - terraform plan
  - depliegue a staging
  - smoke test y ejecucion del script slo_check.py
  - aprobacion manual para despliegue en prod
  - revision si cumple slo, de lo contrario se aplica rollback


## 4. Observabilidad

- Métricas:
  - API: latencia, error rate y disponibilidad
  - Worker: cola, throughput y errores
  - Infra: CPU, memoria y reinicios

- Logs:
  - JSON con trace_id y request_id
  - service, env, version, status
  - Sin secretos en logs

- Trazas:
  - Usar open telemetry en payments-api y risk-worker
  - Considerar flujo de transacción: API -> cola -> DB 

- Alertas:
  - Latencia alta
  - Error rate por encima de umbral
  - Fallo del job de conciliacion
  - Cada alerta va de la mano con su severidad y runbook

## 5. Mantenibilidad

- Modularidad iac:
  - Separar Terraform por módulos: network, compute, data, security
  - Reusar módulos entre ambientes
  - Evitar lógica duplicada y valores en duro 

- Convenciones:
  - Naming 
  - Tags (owner, env, service, cost_center, criticality)
  - Estructura de repositorio y pipeline 
  - Versionadode módulos e imágenes (evitar uso de latest)

- Deuda técnica:
  - Registrar deuda técnica en backlog considerando impacto, riesgo y prioridad
  - Priorizar seguridad, disponibilidad y despliegues

## 6. Operaciones automatizadas

- Runbooks ejecutables:
  - Runbooks para incidentes frecuentes: degradación de API, lag de cola, etc
  - Se considerará: diagnóstico, mitigación, validación y cierre

- Check de SLO:
  - Integrar script slo_check.py en pipeline y si falla un SLO, no se promueve release y se activa rollback

- Resiliencia:
  - Validación antes de cambios (`preflight.sh`) para evitar despliegues inseguros
  - Simulacros controlados de incidente y rollback
  - Evidencia de recuperación: tiempo de detección, tiempo de mitigación y resultado final

## 7. Rollback y respuesta a incidentes

- Rollback:
  - En cada deploy se guarda versión estable previa (imagen y manifiesto)
  - Si sube error rate o latencia se hará un rollback automático

- Respuesta a incidentes:
  - El proceso será: detectar -> contener -> mitigar -> recuperar -> documentar
  - Alertas con severidad y dueño para escalar rápido e integrarlo con otras herramientas
  - Uso combinado de métricas, logs y trazas para diagnóstico

- Post-incidente:
  - Cierre con RCA breve: causa, impacto, acción correctiva y fecha compromiso
  - Actualizar runbooks, alertas y checks para evitar recurrencia

## 8. Riesgos detectados y priorización

- CRITICO
  - Secretos en duro (IaC, K8s y observabilidad)
  - Base de datos expuesta (0.0.0.0/0, pública, sin controles mínimos)
  - Pipeline con permisos amplios y apply automático en push

- ALTO
  - Despliegues con imagen latest y sin versionado 
  - Manifiestos K8s sin hardening suficiente (resources, securityContext, probes completas)
  - Alertas poco accionables o inseguras

- MEDIO
  - Convenciones y tagging incompletos eniac
  - Duplicación y deuda técnica en artefactos base/track

## 9. Riesgos residuales

- No cubrir 100% de hardening inicialmente y tener que corregirlo por fases
- Observabilidad parcial inicialmente
- Dependencia de capacidad del equipo (1-2 DevOps) hazta que se implementen runbooks ejecutables, automatización y guardrails de autoservicio
- Cobertura baja en pruebas de resiliencia
- Riesgos de seguridad sin mitigar

## 10. Plan 30/60/90 días

- 30 dias
 - secretos exposicion de bd y revisar permisos
 - usar tag para versionado y evitar usar latest
 - alertas oara latencia, disponibilidad y error rate
 - documentación de runbooks iniciales y rollback

- 60 dias
  - revision y mejor en hardening, resources security context
  - agregar validacion de SLOs en el pipeline
  - estandarizacion en iac

- 90 dias
  - simulacros de rollback
  - mejorar observabildiad
  - reducir deuda tecnica
  - revision y ajuste de SLOs
