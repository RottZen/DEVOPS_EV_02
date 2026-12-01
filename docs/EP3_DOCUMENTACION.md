# Documentación Técnica — Evaluación Parcial N°3 (DOY0101)

## 1. Arquitectura del Pipeline CI/CD y Trazabilidad (IE4)

El pipeline implementado en [`.github/workflows/ci-cd.yml`](../.github/workflows/ci-cd.yml) integra pruebas automatizadas, controles de cumplimiento normativo, escaneo de seguridad de dependencias y contenedores, validación de observabilidad y despliegue orquestado en la nube.

```mermaid
flowchart LR
    A["Push / PR a main o develop"] --> B["Fase 1: unit-tests<br/>JUnit 5 + JaCoCo >= 70%"]
    B --> C["Fase 2: compliance-audit<br/>compliance-audit.sh + SonarCloud/SonarQube"]
    B --> D["Fase 3: security-scan<br/>Snyk CLI (--severity-threshold=high)"]
    C --> E["Fase 4: docker-build-and-scan<br/>Build Multi-Stage + Trivy + Smoke Test Compose"]
    D --> E
    E -->|Solo rama main| F["Fase 5: deploy-cloud<br/>Amazon ECR/ECS Fargate + CloudWatch Metrics"]
```

---

## 2. Matriz de Cumplimiento de Indicadores de Evaluación (IE1–IE6)

| Indicador | Implementación en el repositorio | Archivos clave |
|---|---|---|
| **IE1. Monitoreo y logging** | Spring Boot Actuator (`/actuator/health`, `/actuator/prometheus`), Micrometer Prometheus, logging estructurado JSON (ECS), alertas Prometheus y logs en CloudWatch (`awslogs`). | [`pom.xml`](../pom.xml), [`application.yml`](../src/main/resources/application.yml), [`VehiculoService.java`](../src/main/java/cl/matiivilla/vehiculos/service/VehiculoService.java), [`alerts.yml`](../observability/prometheus/alerts.yml) |
| **IE2. Despliegue orquestado en la nube** | Definición de tarea y script automatizado para **Amazon ECS Fargate** (AWS Academy `LabRole`), además de manifiestos completos para **Kubernetes** con `Deployment`, `Service`, `ConfigMap`, `ServiceMonitor` y `HPA`. | [`task-definition.json`](../infra/ecs/task-definition.json), [`deploy-ecs.sh`](../infra/ecs/deploy-ecs.sh), [`infra/k8s/`](../infra/k8s/deployment.yaml) |
| **IE3. Dashboard de métricas clave** | Dashboard **Grafana** auto-provisionado (disponibilidad, RPS, errores 4xx/5xx, latencia P95, CPU, Heap JVM, hilos) y plantilla **AWS CloudWatch** con Container Insights + métricas CI/CD (`DeploymentDurationSeconds`, `TestCoveragePercent`, `PipelineErrors`) + `$GITHUB_STEP_SUMMARY`. | [`ms-vehiculos-dashboard.json`](../observability/grafana/dashboards/ms-vehiculos-dashboard.json), [`dashboard-ms-vehiculos.json`](../observability/cloudwatch/dashboard-ms-vehiculos.json) |
| **IE4. Documentación técnica** | Documentación de arquitectura, flujo CI/CD, toma de decisiones técnicas y guía operativa. | [`docs/EP3_DOCUMENTACION.md`](EP3_DOCUMENTACION.md), [`README.md`](../README.md) |
| **IE5. Políticas de cumplimiento** | Auditoría automatizada de secretos, hardening de `Dockerfile` y manifiestos, configuración de SonarCloud/SonarQube, `CODEOWNERS`, plantilla de Pull Request y guía de Branch Protection Rules. | [`compliance-audit.sh`](../scripts/compliance-audit.sh), [`sonar-project.properties`](../sonar-project.properties), [`CODEOWNERS`](../.github/CODEOWNERS), [`pull_request_template.md`](../.github/pull_request_template.md) |
| **IE6. Detención automática ante fallas críticas** | Quality gate JaCoCo (`>= 70%`), `compliance-audit.sh` (`exit 1`), Snyk (`--severity-threshold=high`), Trivy (`exit-code: 1`, `CRITICAL,HIGH`), Sonar Quality Gate (`sonar.qualitygate.wait=true`) y smoke test `/actuator/health`. | [`.github/workflows/ci-cd.yml`](../.github/workflows/ci-cd.yml), [`compliance-audit.sh`](../scripts/compliance-audit.sh) |

---

## 3. Cómo las Herramientas Permiten Tomar Decisiones Técnicas

1. **JaCoCo (`>= 70%`) y SonarCloud / SonarQube**: permiten detectar regresiones de cobertura y deuda técnica antes de fusionar código a `main`. Si un cambio reduce la cobertura o introduce code smells/bugs bloqueantes, el equipo decide refactorizar o ampliar pruebas antes de desplegar.
2. **Snyk y Trivy**: identifican vulnerabilidades conocidas (CVE) tanto en dependencias Maven (`pom.xml`) como en capas del sistema operativo/JRE de la imagen Docker. Permiten priorizar parches de versiones (como las propiedades `tomcat.version` o `jackson-bom.version` en `pom.xml`) o cambios de imagen base antes de llegar a producción.
3. **Auditoría normativa (`scripts/compliance-audit.sh`)**: garantiza que ningún cambio elimine controles obligatorios (usuario no-root, probes de salud, límites de recursos, ausencia de credenciales literales). Evita despliegues con configuraciones inseguras o no observables.
4. **Actuator + Micrometer + Prometheus + Grafana + CloudWatch**:
   - **Latencia P95 y tasa de errores 4xx/5xx**: permiten detectar degradaciones tras un despliegue o rutas con fallas frecuentes y decidir hacer rollback o escalar réplicas.
   - **CPU, Memoria Heap JVM y HPA**: permiten ajustar `requests`/`limits` de contenedores o umbrales de autoescalado con datos reales de consumo.
   - **Logs estructurados JSON (`ecs`)**: facilitan filtrar eventos `WARN` y `ERROR` por `log.level` y `log.logger` en CloudWatch Logs Insights para diagnosticar incidentes rápidamente.
   - **Métricas CI/CD (`DeploymentDurationSeconds`, `TestCoveragePercent`, `PipelineErrors`)**: permiten medir estabilidad del proceso de entrega y detectar cuellos de botella en compilación o despliegue.

---

## 4. Evidencias de Ejecución en Vivo (IE1–IE5)

### 4.1 IE1 — Monitoreo, métricas Prometheus y logging estructurado JSON
- **Endpoint `/actuator/health`** mostrando estado `UP` del microservicio, base de datos `MySQL` y sondas `liveness`/`readiness`:

![Actuator Health UP](evidencias/ie1-actuator-health-up.png)

- **Endpoint `/actuator/prometheus`** exponiendo métricas Micrometer en tiempo real:

![Actuator Prometheus](evidencias/ie1-actuator-prometheus.jpg)

- **Petición controlada HTTP 404 (`GET /api/v1/vehiculos/999`)** en Swagger UI para generar evento `WARN` trazable:

![Swagger 404 WARN](evidencias/ie1-swagger-404-warn.png)

- **CloudWatch Logs (`/ecs/ms-vehiculos`)** mostrando el evento estructurado en formato JSON (ECS) con `log.level: WARN`, `service.name: ms-vehiculos` y mensaje `Vehiculo no encontrado id=999`:

![CloudWatch Logs JSON](evidencias/ie1-cloudwatch-logs-json.jpg)

### 4.2 IE2 — Despliegue orquestado en Amazon ECS (Fargate)
- **Clúster `doy0101-ecs` Activo** con **Container Insights** habilitado y servicio `ms-vehiculos` en Fargate (`1/1 tareas en ejecución`):

![ECS Cluster y Servicio Activo](evidencias/ie2-ecs-cluster-servicio-activo.jpg)

- **Prueba funcional en vivo (`POST /api/v1/vehiculos` -> `201 Created`)** sobre el servicio desplegado en ECS Fargate (`100.26.224.87:9004`):

![Swagger POST 201 en vivo](evidencias/ie2-swagger-post-201-en-vivo.png)

### 4.3 IE3 — Dashboards y métricas clave integradas al proceso CI/CD
- **Pipeline CI/CD completo en verde** (5 fases aprobadas en `7m 1s`, commit `0e50624`):

![Pipeline verde completo](evidencias/ie3-pipeline-verde-completo.png)

- **Cobertura de pruebas JaCoCo (`100.00%`)** publicada en el resumen del workflow:

![Cobertura JaCoCo 100](evidencias/ie3-cobertura-jacoco-100.png)

- **Resumen ejecutivo CI/CD** con estado de despliegue ECS, cobertura, duración (`164s`) y URLs en vivo:

![Resumen CI/CD y URLs en vivo](evidencias/ie3-resumen-cicd-urls-vivo.png)

- **Dashboard CloudWatch (`doy0101-ms-vehiculos`)** — métricas de infraestructura ECS Container Insights (CPU, memoria, tareas activas vs deseadas y tráfico de red):

![CloudWatch Dashboard Infraestructura](evidencias/ie3-cloudwatch-dashboard-infra.png)

- **Dashboard CloudWatch (`doy0101-ms-vehiculos`)** — métricas personalizadas CI/CD (`DOY0101/CICD`: tiempo de despliegue, cobertura `100%`, `0` errores) y tabla de Logs Insights (`WARN`/`ERROR`):

![CloudWatch Dashboard CI/CD y Logs](evidencias/ie3-cloudwatch-dashboard-cicd-logs.png)

### 4.4 IE5 — Políticas de cumplimiento y protección de rama
- **Regla de Branch Protection activa sobre `main`** exigiendo Pull Request y aprobación de los status checks obligatorios:

![Branch Protection main](evidencias/ie5-branch-protection-main.png)

---

## 5. Configuración en GitHub y AWS (Checklist de Operación)

### 5.1 Secrets y Variables en GitHub (`Settings > Secrets and variables > Actions`)

- **Secrets obligatorios / recomendados**:
  - `SNYK_TOKEN`: token de autenticación de Snyk (ya utilizado en EV02).
  - `SONAR_TOKEN`: *(opcional)* token de SonarCloud/SonarQube para activar el Quality Gate remoto.
  - `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`: credenciales temporales de AWS Academy Learner Lab (o IAM) para desplegar en ECS y enviar métricas a CloudWatch.
- **Variables (`Variables` tab)**:
  - `AWS_REGION`: `us-east-1`
  - `ECR_REPOSITORY`: nombre del repositorio ECR (`ms-vehiculos`)
  - `ECS_CLUSTER`: nombre del clúster ECS (`doy0101-ecs`)
  - `ECS_SERVICE`: nombre del servicio ECS (`ms-vehiculos`)
  - `SONAR_ORGANIZATION` y `SONAR_HOST_URL`: *(si se usa SonarCloud / servidor Sonar propio)*

### 5.2 Branch Protection Rules en GitHub (`Settings > Branches > Add branch protection rule`)

Configurado sobre la rama `main`:
1. **Require a pull request before merging** (mínimo 1 aprobación y **Require review from Code Owners**).
2. **Require status checks to pass before merging** con los jobs:
   - `Pruebas Unitarias y JaCoCo (>=70%)`
   - `Auditoría de Cumplimiento y Calidad`
   - `Análisis de Seguridad con Snyk`
   - `Build Docker, Trivy y Observabilidad`

---

## 6. Demostración de Detención Automática del Pipeline (IE6)

### 6.1 Evidencia real registrada (Bloqueo por vulnerabilidades `HIGH` en Snyk)
Durante la ejecución del pipeline sobre el commit `bfe0701` (con `spring-boot-starter-parent:4.0.8`), el job `security-scan` (`snyk test --maven-aggregate-project --severity-threshold=high`) detectó **4 vulnerabilidades `HIGH`** (`SNYK-JAVA-ORGSPRINGFRAMEWORK-22727152`, `22727191`, `22727208` y `SNYK-JAVA-ORGSPRINGFRAMEWORKBOOT-22729051`) y detuvo automáticamente el pipeline con `exit code 1`, impidiendo construir la imagen Docker y desplegar en la nube:

![Bloqueo Snyk IE6](evidencias/ie6-bloqueo-snyk-4-high.png)

La falla se corrigió en el commit `02df4e1` actualizando `spring-boot-starter-parent` a la versión `4.0.10`, tras lo cual `security-scan` volvió a pasar en verde.

### 6.2 Evidencia real registrada (Bloqueo en contenedor Docker con Trivy)
Durante la ejecución sobre el commit `eca3a02`, el artefacto Java (`app/app.jar`) obtuvo **0 vulnerabilidades**, pero **Trivy** detectó **3 hallazgos `HIGH`** en paquetes base de `alpine 3.24.4` (`libcrypto3`, `libssl3`, `openssl` versión `3.5.9-r1`, `CVE-2026-124709` con parche disponible `3.5.9-r2`) y detuvo el pipeline (`exit code 1`) antes del smoke test y despliegue en la nube:

![Resumen Trivy IE6](evidencias/ie6-bloqueo-trivy-resumen.png)

![Detalle CVE Trivy IE6](evidencias/ie6-bloqueo-trivy-detalle-cve.png)

La falla se corrigió en el commit `46ecfcc` agregando `apk upgrade --no-cache` en `Dockerfile`.

### 6.3 Pruebas adicionales reproducibles en rama/PR de prueba
Para demostrar otros bloqueos en una rama de prueba / Pull Request (sin afectar `main`):

- **Opción A (Falla de cumplimiento / secreto expuesto)**: agregar temporalmente una línea de prueba `password: clave_insegura_demo` en `src/main/resources/application.yml` y hacer push a una rama de prueba. El job `compliance-audit` fallará en `scripts/compliance-audit.sh` con código `1` e impedirá continuar hacia `docker-build-and-scan` y `deploy-cloud`.
- **Opción B (Falla de calidad / cobertura)**: comentar temporalmente tests en `VehiculoServiceTest.java` para bajar la cobertura bajo `70%`. El job `unit-tests` fallará en `jacoco:check` y detendrá todo el pipeline.

Luego revertir el cambio de prueba y verificar el pipeline en verde.

---

## 7. Cierre, Reflexión Individual y Declaración de Uso de IA

### 7.1 Declaración de Uso de Herramientas de IA
- **Herramienta(s) utilizada(s):** Google Gemini (referenciado según normativa institucional en https://bibliotecas.duoc.cl/ia).
- **Cómo se aplicó y validó:** Se utilizó como apoyo técnico para estructurar el diagrama y la documentación del flujo CI/CD, depurar la sintaxis de GitHub Actions y detectar errores puntuales durante la puesta en marcha en AWS y seguridad (como la restricción de AWS EC2 sobre el nombre de Security Group `sg-ms-vehiculos` corregido a `ms-vehiculos-sg`, el salto de línea en la variable `ECS_CLUSTER`, la actualización de `aquasecurity/trivy-action` a `v0.36.0` y el parcheo de vulnerabilidades en `pom.xml` y `Dockerfile`). Todo el funcionamiento fue validado mediante ejecuciones reales del pipeline en GitHub Actions y verificación directa sobre Amazon ECS, CloudWatch y Swagger UI.

### 7.2 Conclusiones
La extensión del pipeline CI/CD de `ms-vehiculos` me permitió transformar una entrega básica en contenedores hacia un flujo DevOps completo con observabilidad, despliegue orquestado en la nube y cumplimiento automatizado. Al integrar Spring Boot Actuator, Micrometer/Prometheus, logging estructurado en formato JSON (ECS) y el despliegue automatizado en Amazon ECS Fargate con AWS CloudWatch, logré visibilidad real sobre la disponibilidad del servicio, el consumo de CPU y memoria, los errores registrados (`WARN` en `/ecs/ms-vehiculos`) y el desempeño del propio proceso de entrega (`100%` de cobertura JaCoCo y `164s` en la fase de despliegue).

Uno de los aportes más relevantes del trabajo fue comprobar en la práctica el funcionamiento de las puertas de calidad y seguridad del pipeline: Snyk detuvo automáticamente la integración al detectar 4 vulnerabilidades `HIGH` en Spring Boot `4.0.8` (resueltas al actualizar a `4.0.10`), y posteriormente Trivy volvió a frenar el despliegue al detectar `CVE-2026-124709` en OpenSSL de la imagen base Alpine (corregido mediante `apk upgrade --no-cache`). Sumado al script de auditoría normativa (`compliance-audit.sh`) y a la regla de Branch Protection en `main`, se garantiza que ningún cambio inseguro o con baja cobertura llegue al entorno orquestado.

Entre las principales dificultades técnicas que resolví estuvieron la renovación de credenciales de Snyk, el ajuste de restricciones de nombres en AWS (`ms-vehiculos-sg`), la limpieza de saltos de línea en variables de GitHub Actions y la incorporación de MySQL como contenedor sidecar en Fargate para asegurar la salud del servicio (`db: UP`) sin aprovisionar infraestructura adicional. Con esto comprobé que combinar métricas de infraestructura, logs estructurados y controles automatizados reduce el riesgo operativo y entrega evidencia concreta para tomar decisiones técnicas informadas.

### 7.3 Reflexión Individual (Diego Gajardo)
Al desarrollar de manera individual toda la extensión del proyecto aprendí a conectar de extremo a extremo el código de un microservicio con su operación real en la nube: desde exponer métricas y logs estructurados hasta verlos reflejados en un dashboard de CloudWatch tras un despliegue automatizado en ECS Fargate. El mayor aprendizaje vino precisamente de los errores reales durante las pruebas —las detenciones de Snyk y Trivy y los rechazos de parámetros en AWS—, ya que me obligaron a entender qué estaba validando cada herramienta en lugar de solo mirar si el pipeline salía en verde. Como contribución íntegra al proyecto, configuré e instrumenté la observabilidad de `ms-vehiculos`, el pipeline CI/CD completo con bloqueos de seguridad y cumplimiento, las credenciales y despliegue en AWS Academy, la protección de la rama `main` y la validación funcional en vivo sobre Swagger, CloudWatch y GitHub Actions.
