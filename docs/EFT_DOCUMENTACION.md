# Documentación Técnica Final — Evaluación Final Transversal (EFT — DOY0101)

**Microservicio:** `ms-vehiculos` (Java 21 + Spring Boot 4.0.10 + MySQL 8.0)  
**Autor:** Diego Gajardo  
**Repositorio:** `https://github.com/RottZen/DEVOPS_EV_02`

---

## 1. Modelos de Ramificación y Estrategia Elegida (IE1, IE2, IE5)

### 1.1 Comparativa de modelos de ramificación en entornos colaborativos en la nube

| Modelo | Estructura de ramas | Ventajas en la nube | Desventajas / Cuándo evitarlo |
|---|---|---|---|
| **Git Flow** | `main` (producción), `develop` (integración), `feature/*`, `release/*`, `hotfix/*` | Separa claramente código productivo de integración continua; permite corregir urgencias (`hotfix/*`) sin mezclar funcionalidades incompletas y facilita auditoría/trazabilidad por entorno. | Mayor ceremonia de ramas y merges; puede ser lento si no se automatizan las validaciones por Pull Request. |
| **GitHub Flow** | `main` (siempre desplegable) + ramas cortas `feature/*` integradas vía PR | Muy simple y veloz; ideal para despliegue continuo directo a un único entorno con feature flags. | No distingue una etapa de integración (`develop`) previa a producción para validar múltiples cambios juntos antes de liberar. |
| **Trunk-Based Development** | Rama única `main` (trunk) con commits muy pequeños o ramas de vida < 24 h | Minimiza conflictos de merge y acelera CI/CD al máximo. | Exige cobertura de pruebas, feature flags y automatización muy madura; riesgoso sin revisión estricta por entorno. |

### 1.2 Estrategia seleccionada y justificación: **Git Flow adaptado**
Se adoptó **Git Flow adaptado** (`main`, `develop`, `feature/*`, `hotfix/*`) porque equilibra **trazabilidad normativa** con **automatización CI/CD**:
- A diferencia de *Trunk-Based*, protege `main` como reflejo estricto de producción y concentra la integración previa en `develop`.
- A diferencia de *GitHub Flow*, permite separar nuevas funcionalidades (`feature/*` → `develop`) de correcciones urgentes (`hotfix/*` → `main` y retroportadas a `develop`), disparando pipelines diferenciados según el evento (`push` a `develop`, `pull_request` a `main`/`develop`, y despliegue productivo únicamente en `main`).

### 1.3 Propósito de ramas y convenciones de trabajo

| Rama | Propósito | Origen | Destino (vía PR) | Disparador CI/CD |
|---|---|---|---|---|
| `main` | Código estable y listo para producción | — | Protegida (solo PRs aprobados) | CI completo + publicación GHCR + despliegue ECS Fargate + métricas CloudWatch |
| `develop` | Rama de integración continua y validación conjunta | `main` | `main` (vía PR) | CI completo + pruebas de aceptación E2E + publicación `:develop` en GHCR |
| `feature/*` | Desarrollo de nuevas capacidades (ej. `feature/eft-aceptacion-istio-ghcr`) | `develop` | `develop` (vía PR) | CI completo en PR |
| `hotfix/*` | Correcciones urgentes o de configuración/seguridad (ej. `hotfix/dependabot-target-develop`) | `main` | `main` (y sincronización a `develop`) | CI completo en PR antes de fusionar a `main` |

- **Convención de commits (*Conventional Commits*):** `tipo(alcance): descripción breve` seguido de cuerpo explicativo de decisiones técnicas. Tipos usados: `feat`, `fix`, `docs`, `ci`, `build`.
- **Convención de Pull Requests:** plantilla obligatoria en [`.github/pull_request_template.md`](../.github/pull_request_template.md), revisores automáticos en [`.github/CODEOWNERS`](../.github/CODEOWNERS) y **Branch Protection Rule** activa sobre `main`.

### 1.4 Trazabilidad del flujo colaborativo (IE3)
Comandos Git aplicados para simular y materializar el flujo completo:
```bash
# 1. Crear rama de integración develop desde main
git checkout -b develop
git push -u origin develop

# 2. Desarrollar nueva capacidad en rama feature
git checkout -b feature/eft-aceptacion-istio-ghcr
git add .
git commit -m "feat(eft): agregar pruebas E2E, manifiestos Istio y publicacion GHCR"
git push -u origin feature/eft-aceptacion-istio-ghcr
# -> Pull Request hacia develop (validado por CI) y posterior PR develop -> main

# 3. Aplicar corrección urgente en rama hotfix desde main
git checkout main
git checkout -b hotfix/dependabot-target-develop
git add .github/dependabot.yml
git commit -m "fix(gitflow): dirigir PRs de Dependabot hacia rama develop"
git push -u origin hotfix/dependabot-target-develop
# -> Pull Request hacia main (validado por los 4 status checks obligatorios)
```

---

## 2. Arquitectura CI/CD, Contenedores, Orquestación y Observabilidad

```mermaid
flowchart LR
    A["Git Flow<br/>feature/* -> develop -> main<br/>hotfix/* -> main"] --> B["Fase 1: unit-tests<br/>JUnit 5 + JaCoCo >= 70%"]
    B --> C["Fase 2: compliance-audit<br/>compliance-audit.sh + SonarCloud/SonarQube"]
    B --> D["Fase 3: security-scan<br/>Snyk CLI / Trivy FS"]
    C --> E["Fase 4: docker-build-and-scan<br/>Multi-stage + Trivy + Compose + acceptance-tests.sh + GHCR"]
    D --> E
    E -->|Solo push a main| F["Fase 5: deploy-cloud<br/>ECR + ECS Fargate + CloudWatch Dashboard & DOY0101/CICD"]
```

---

## 3. Matriz Completa de Indicadores EFT (IE1–IE13)

| Indicador | Implementación técnica en el repositorio | Archivos / Evidencias |
|---|---|---|
| **IE1–IE3, IE5. Modelos de ramificación, flujo Git y convenciones** | Estrategia Git Flow adaptado (`main`, `develop`, `feature/*`, `hotfix/*`), Pull Requests documentados, Conventional Commits, `CODEOWNERS` y plantilla PR. | [`docs/EFT_DOCUMENTACION.md`](EFT_DOCUMENTACION.md), [`CODEOWNERS`](../.github/CODEOWNERS), [`pull_request_template.md`](../.github/pull_request_template.md), [`dependabot.yml`](../.github/dependabot.yml) |
| **IE4. Automatización CI/CD** | Pipeline de 5 fases en GitHub Actions disparado en `push` a `main`/`develop` y `pull_request` a `main`/`develop`. | [`.github/workflows/ci-cd.yml`](../.github/workflows/ci-cd.yml), [`ie3-pipeline-verde-completo.png`](evidencias/ie3-pipeline-verde-completo.png) |
| **IE6. Contenedores** | `Dockerfile` multi-stage (`maven:3.9.9-eclipse-temurin-21-alpine` → `eclipse-temurin:21-jre-alpine`), usuario no-root `appuser`, `apk upgrade --no-cache` y `HEALTHCHECK`. | [`Dockerfile`](../Dockerfile), [`docker-compose.yml`](../docker-compose.yml) |
| **IE7. Pruebas automatizadas y publicación de imagen** | Pruebas unitarias JUnit 5 + JaCoCo (`100%` cobertura), pruebas de aceptación CRUD E2E contra el contenedor vivo y publicación automática de imagen en **GHCR** (`ghcr.io`) y **ECR**. | [`VehiculoServiceTest.java`](../src/test/java/cl/matiivilla/vehiculos/service/VehiculoServiceTest.java), [`VehiculoControllerTest.java`](../src/test/java/cl/matiivilla/vehiculos/controller/VehiculoControllerTest.java), [`acceptance-tests.sh`](../scripts/acceptance-tests.sh), [`ie3-cobertura-jacoco-100.png`](evidencias/ie3-cobertura-jacoco-100.png) |
| **IE8. Escalabilidad y seguridad** | Escaneo de dependencias (Snyk / Dependabot), escaneo de imagen (Trivy), variables/secrets protegidos en GitHub Actions, límites CPU/RAM en Docker/ECS/K8s y `HorizontalPodAutoscaler` (2–5 réplicas, CPU 70%, RAM 80%). | [`pom.xml`](../pom.xml), [`hpa.yaml`](../infra/k8s/hpa.yaml), [`deployment.yaml`](../infra/k8s/deployment.yaml), [`ie6-bloqueo-snyk-4-high.png`](evidencias/ie6-bloqueo-snyk-4-high.png), [`ie6-bloqueo-trivy-detalle-cve.png`](evidencias/ie6-bloqueo-trivy-detalle-cve.png) |
| **IE9. Despliegue automático, trazabilidad y bloqueo ante fallas** | Detención automática demostrada ante fallas críticas de Snyk y Trivy, y despliegue continuo automatizado hacia Amazon ECS Fargate en `main` con trazabilidad por SHA. | [`deploy-ecs.sh`](../infra/ecs/deploy-ecs.sh), [`ie3-resumen-cicd-urls-vivo.png`](evidencias/ie3-resumen-cicd-urls-vivo.png) |
| **IE10. Orquestación de contenedores** | Orquestación local (`docker-compose.yml`), nube gestionada (**Amazon ECS Fargate** con MySQL sidecar y Service Connect / Container Insights) y **Kubernetes** completo. | [`task-definition.json`](../infra/ecs/task-definition.json), [`infra/k8s/`](../infra/k8s/deployment.yaml), [`ie2-ecs-cluster-servicio-activo.jpg`](evidencias/ie2-ecs-cluster-servicio-activo.jpg) |
| **IE11. Monitoreo y logging** | Spring Boot Actuator (`/actuator/health`, `/actuator/prometheus`), logs estructurados ECS JSON (`VehiculoService` + CloudWatch `/ecs/ms-vehiculos`), Prometheus con 5 reglas de alerta. | [`application.yml`](../src/main/resources/application.yml), [`alerts.yml`](../observability/prometheus/alerts.yml), [`ie1-actuator-health-up.png`](evidencias/ie1-actuator-health-up.png), [`ie1-cloudwatch-logs-json.jpg`](evidencias/ie1-cloudwatch-logs-json.jpg) |
| **IE12. Istio Service Mesh y CloudWatch Dashboards** | Manifiestos Istio (`Gateway`, `VirtualService` con timeouts/retries, `DestinationRule` con mTLS y circuit breaker, `Telemetry` Prometheus) + Dashboard CloudWatch `doy0101-ms-vehiculos` y Dashboard Grafana. | [`infra/k8s/istio/`](../infra/k8s/istio/virtualservice.yaml), [`dashboard-ms-vehiculos.json`](../observability/cloudwatch/dashboard-ms-vehiculos.json), [`ms-vehiculos-dashboard.json`](../observability/grafana/dashboards/ms-vehiculos-dashboard.json), [`ie3-cloudwatch-dashboard-infra.png`](evidencias/ie3-cloudwatch-dashboard-infra.png), [`ie3-cloudwatch-dashboard-cicd-logs.png`](evidencias/ie3-cloudwatch-dashboard-cicd-logs.png) |
| **IE13. Pruebas de aceptación y políticas de cumplimiento** | Pruebas E2E `acceptance-tests.sh` previas al despliegue, auditoría normativa `compliance-audit.sh`, `sonar-project.properties` y Branch Protection Rules activas sobre `main`. | [`acceptance-tests.sh`](../scripts/acceptance-tests.sh), [`compliance-audit.sh`](../scripts/compliance-audit.sh), [`sonar-project.properties`](../sonar-project.properties), [`ie5-branch-protection-main.png`](evidencias/ie5-branch-protection-main.png) |

### 3.1 Evidencias de Flujo Git Flow, Pull Requests y SonarCloud (EFT)
- **Pull Requests `#14` (`feature/eft-aceptacion-istio-ghcr`) y `#15` (`hotfix/dependabot-target-develop`) fusionados en `main` con `7/7` checks aprobados:**

![PRs Git Flow fusionados](evidencias/ie3-prs-gitflow-merged.jpg)

- **Checks aprobados en PR incluyendo SonarCloud (`Quality Gate passed`), Snyk, Auditoría, JaCoCo, Trivy y Pruebas de Aceptación E2E:**

![SonarCloud y checks en PR](evidencias/ie8-sonarcloud-pr-checks-verde.jpg)

---

## 4. Cierre, Reflexión Individual y Declaración de Uso de IA

### 4.1 Declaración de Uso de Herramientas de IA
- **Herramienta utilizada:** Google Gemini (citado según https://bibliotecas.duoc.cl/ia).
- **Aplicación y validación:** Se empleó como apoyo técnico para estructurar la documentación, validar configuraciones de GitHub Actions, Istio, Kubernetes y AWS ECS, y diagnosticar errores reales durante la ejecución del pipeline (restricción de nombre de Security Group `sg-ms-vehiculos` corregida a `ms-vehiculos-sg`, salto de línea en `ECS_CLUSTER`, versión `v0.36.0` de `trivy-action`, y remediación de CVEs detectados por Snyk y Trivy). Cada configuración fue verificada mediante ejecuciones reales en GitHub Actions, pruebas CRUD en Swagger UI y métricas en AWS CloudWatch.

### 4.2 Conclusiones
La consolidación del ciclo de vida completo de `ms-vehiculos` demostró cómo integrar en un solo flujo automatizado el control de versiones (Git Flow), la calidad de código (JUnit 5, JaCoCo `100%`, SonarQube/compliance audit), la seguridad continua (Snyk, Trivy, Dependabot, Branch Protection), la aceptación funcional (pruebas CRUD E2E), la orquestación (Docker Compose, Kubernetes + Istio y Amazon ECS Fargate) y la observabilidad (Actuator, Prometheus, Grafana y CloudWatch). Los bloqueos reales de Snyk y Trivy evidenciaron en la práctica que automatizar estas puertas evita llevar vulnerabilidades conocidas a producción, y que exponer métricas de negocio, infraestructura y del propio pipeline (`DeploymentDurationSeconds`, `TestCoveragePercent`, `PipelineErrors`) entrega base objetiva para operar y mejorar continuamente el sistema.

### 4.3 Reflexión Individual (Diego Gajardo)
Desarrollar de forma individual la integración completa desde el repositorio hasta la nube simulada en AWS Academy me permitió comprender la relación real entre cada fase de DevOps: cómo una regla de ramificación y revisión protege `main`, cómo los escaneos automáticos detienen errores antes de empaquetar o desplegar, y cómo la observabilidad permite comprobar en segundos si una petición falló (`404` en Swagger reflejado como `WARN` JSON en CloudWatch) o cuánto consume el servicio en Fargate. Superar errores reales en vivo —credenciales, restricciones de AWS y CVEs en dependencias e imagen base— consolidó mi dominio técnico del pipeline completo para defenderlo y explicarlo con fundamento.
