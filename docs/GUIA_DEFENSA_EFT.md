# Guía de Defensa Oral Individual — EFT DOY0101 (80% de la Nota)

**Duración de preguntas:** 6 a 8 minutos frente al docente  
**Regla clave:** Mostrar el repositorio vivo en GitHub (`https://github.com/RottZen/DEVOPS_EV_02`) y responder con precisión técnica basándote en tus archivos reales.

---

## 1. Ruta rápida de pestañas a tener abiertas antes de presentar

1. **Repositorio principal y ramas (`IE1, IE2, IE3`):** `https://github.com/RottZen/DEVOPS_EV_02` (mostrar ramas `main`, `develop`, `feature/*`, `hotfix/*` y los Pull Requests cerrados).
2. **Documentación EFT (`IE5, IE1–IE13`):** `docs/EFT_DOCUMENTACION.md`.
3. **Pipeline CI/CD (`IE4, IE7, IE8, IE9`):** `.github/workflows/ci-cd.yml` + pestaña **Actions** (mostrar una corrida en verde y una detenida por Snyk/Trivy).
4. **Contenedor y Seguridad (`IE6, IE8`):** `Dockerfile`, `scripts/compliance-audit.sh` y `Settings > Branches` (Branch Protection en `main`).
5. **Orquestación y Service Mesh (`IE10, IE12`):** `infra/ecs/task-definition.json`, `infra/k8s/deployment.yaml`, `infra/k8s/hpa.yaml` e `infra/k8s/istio/`.
6. **Observabilidad y Pruebas (`IE11, IE12, IE13`):** `src/main/resources/application.yml`, `scripts/acceptance-tests.sh` y capturas en `docs/evidencias/` (CloudWatch Dashboard, Logs JSON, Actuator/Prometheus).

---

## 2. Banco de preguntas probables del docente y respuestas concretas

### Tema 1: Flujos de trabajo DevOps y Git (`IE1, IE2, IE3, IE5` — 10%)
- **¿Qué modelos de ramificación conoces y por qué elegiste Git Flow?**
  - *Respuesta:* Conozco **Git Flow**, **GitHub Flow** y **Trunk-Based Development**. Elegí **Git Flow adaptado** (`main`, `develop`, `feature/*`, `hotfix/*`) porque separa el código productivo (`main`) de la integración continua (`develop`), permite corregir incidencias urgentes en `hotfix/*` sin arrastrar funcionalidades inacabadas de `feature/*`, y se alinea con disparadores diferenciados en GitHub Actions y Branch Protection en `main`.
- **¿Cómo aseguras trazabilidad y buenas prácticas al colaborar?**
  - *Respuesta:* Mediante *Conventional Commits* (`feat`, `fix`, `docs`) con descripción técnica, Pull Requests obligatorios con plantilla (`.github/pull_request_template.md`), revisores automáticos (`CODEOWNERS`) y 4 *status checks* obligatorios antes de hacer merge a `main`.

### Tema 2: Uso de contenedores (`IE6` — 10%)
- **¿Qué buenas prácticas aplicaste en tu `Dockerfile`?**
  - *Respuesta:* Build **multi-stage** (`maven:3.9.9-eclipse-temurin-21-alpine` para compilar y `eclipse-temurin:21-jre-alpine` solo para ejecutar el `.jar`), reducción de vulnerabilidades del SO con `apk upgrade --no-cache` (que corrigió `CVE-2026-124709` en OpenSSL), ejecución con **usuario no-root** (`appuser`), `HEALTHCHECK` apuntando a `/actuator/health` y parámetros JVM de contenedor (`-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0`).

### Tema 3: Escalabilidad, seguridad y bloqueo de pipeline (`IE7, IE8, IE9, IE13` — 10%+)
- **¿Cómo garantizas calidad y seguridad antes de desplegar?**
  - *Respuesta:* En capas: (1) Pruebas unitarias JUnit 5 + **JaCoCo** con gate obligatorio `>= 70%` (actualmente `100%`); (2) **compliance-audit.sh** + soporte **SonarQube/SonarCloud**; (3) **Snyk** + **Dependabot** para dependencias Maven y **Trivy** para vulnerabilidades de la imagen Docker (`CRITICAL,HIGH`); (4) **acceptance-tests.sh** que valida CRUD real (`POST 201`, `GET 200`, `PUT 200`, `DELETE 204`, `GET 404`) contra el contenedor levantado; (5) secrets/variables protegidas en GitHub Actions (sin credenciales hardcodeadas en `application.yml`).
- **¿Cómo demostraste que el pipeline se detiene ante fallas críticas?**
  - *Respuesta:* Tengo dos detenciones reales documentadas en `docs/evidencias/`: primero **Snyk** bloqueó con `exit code 1` al detectar 4 CVEs `HIGH` en Spring Boot `4.0.8` (resuelto subiendo a `4.0.10`), y luego **Trivy** bloqueó por `CVE-2026-124709` en Alpine (resuelto con `apk upgrade`).
- **¿Cómo manejas escalabilidad?**
  - *Respuesta:* En Kubernetes mediante límites de CPU/RAM (`requests`/`limits`) en `deployment.yaml` y un **HorizontalPodAutoscaler (`hpa.yaml`)** que escala de `2` a `5` réplicas al superar `70%` de CPU o `80%` de memoria; y en Amazon ECS Fargate usando tareas desacopladas con balanceo/capacidad configurable por servicio.

### Tema 4: Orquestación de contenedores (`IE10` — 15%)
- **¿Cómo orquestas los servicios en local y en la nube?**
  - *Respuesta:* En local/CI con **`docker-compose.yml`** levantando `mysql-db`, `ms-vehiculos`, `prometheus` y `grafana` conectados por red interna `devops-net` y `depends_on` con `healthcheck`. En nube con **Amazon ECS Fargate** (`infra/ecs/task-definition.json` + `deploy-ecs.sh`) ejecutando `ms-vehiculos` junto a MySQL como contenedor sidecar en `127.0.0.1:3306`, y en **Kubernetes** (`infra/k8s/`) con `Deployment`, `Service`, `ConfigMap`, `Secret`, `ServiceMonitor` y `HPA`.

### Tema 5: Monitoreo, logging, Istio y CloudWatch (`IE11, IE12` — 15%)
- **¿Cómo implementaste monitoreo y logging?**
  - *Respuesta:* Instrumenté Spring Boot **Actuator** y **Micrometer Prometheus** (`/actuator/health/liveness`, `/actuator/health/readiness`, `/actuator/prometheus`) y activé **logging estructurado en JSON formato ECS** (`logging.structured.format.console: ecs`) con logs `INFO`/`WARN` en `VehiculoService.java`. En AWS, ECS envía esos logs a CloudWatch Logs (`/ecs/ms-vehiculos`), Container Insights mide CPU/memoria/red/tareas y el pipeline envía métricas propias al namespace `DOY0101/CICD` (`DeploymentDurationSeconds`, `TestCoveragePercent`, `PipelineErrors`), todo visible en el dashboard `doy0101-ms-vehiculos`.
- **¿Qué rol cumple Istio en tu arquitectura Kubernetes?**
  - *Respuesta:* En `infra/k8s/istio/` habilita el Service Mesh (`istio-injection: enabled` en `namespace.yaml`), gestiona el tráfico entrante con `Gateway` y `VirtualService` (timeouts de `5s` y 3 reintentos), aplica seguridad y resiliencia entre servicios en `DestinationRule` (`ISTIO_MUTUAL` mTLS + *circuit breaker* con `outlierDetection`) y exporta telemetría de red hacia Prometheus (`telemetry.yaml`).
