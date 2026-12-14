# `ms-vehiculos` — Microservicio con Ciclo de Vida DevOps Completo (DOY0101)

Microservicio REST CRUD de vehículos desarrollado con **Java 21**, **Spring Boot 4.0.10**, **Spring Data JPA** y **MySQL 8.0**, instrumentado para **Evaluación Parcial N°3** y **Evaluación Final Transversal (EFT — Ingeniería DevOps)**.

## Estrategia de Ramificación (Git Flow Adaptado)

- `main`: rama protegida de producción (despliega a Amazon ECS Fargate y publica `:latest` en GHCR).
- `develop`: rama de integración continua (ejecuta pruebas, auditoría, seguridad, aceptación E2E y publica `:develop` en GHCR).
- `feature/*`: desarrollo de nuevas funcionalidades integradas hacia `develop` mediante Pull Request.
- `hotfix/*`: correcciones urgentes desde `main` integradas mediante Pull Request con los 4 *status checks* obligatorios.

## Stack de Observabilidad y Endpoints

- **API REST & Swagger**: `http://localhost:9004/swagger-ui.html`
- **Health Probes (Actuator)**: `http://localhost:9004/actuator/health` (`/liveness` y `/readiness`)
- **Métricas Prometheus (Micrometer)**: `http://localhost:9004/actuator/prometheus`
- **Logging Estructurado (ECS JSON)**: configurable mediante `LOG_FORMAT=ecs` (por defecto)
- **Prometheus**: `http://localhost:9090` (con reglas de alerta en [`observability/prometheus/alerts.yml`](observability/prometheus/alerts.yml))
- **Grafana**: `http://localhost:3000` (credenciales locales por defecto `admin` / `admin`, dashboard pre-cargado)

## Ejecución local, Pruebas y Auditoría

```bash
docker compose up -d --build
chmod +x scripts/acceptance-tests.sh && ./scripts/acceptance-tests.sh http://localhost:9004
docker compose down -v
```

Pruebas unitarias, cobertura JaCoCo (`>=70%`) y auditoría normativa:

```bash
./mvnw clean verify
chmod +x scripts/compliance-audit.sh && ./scripts/compliance-audit.sh
```

## Orquestación en la Nube e Istio

- **Amazon ECS Fargate + CloudWatch**: [`infra/ecs/task-definition.json`](infra/ecs/task-definition.json) y [`infra/ecs/deploy-ecs.sh`](infra/ecs/deploy-ecs.sh)
- **Kubernetes + Istio Service Mesh**: [`infra/k8s/`](infra/k8s/deployment.yaml) e [`infra/k8s/istio/`](infra/k8s/istio/virtualservice.yaml)

## Documentación y Defensa

- **Evaluación Final Transversal (EFT):** [`docs/EFT_DOCUMENTACION.md`](docs/EFT_DOCUMENTACION.md)
- **Guía para Defensa Oral Individual (80%):** [`docs/GUIA_DEFENSA_EFT.md`](docs/GUIA_DEFENSA_EFT.md)
- **Evaluación Parcial N°3 (EP3):** [`docs/EP3_DOCUMENTACION.md`](docs/EP3_DOCUMENTACION.md)
