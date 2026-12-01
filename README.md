# `ms-vehiculos` — Microservicio con Pipeline CI/CD, Observabilidad y Cumplimiento (DOY0101)

Microservicio REST CRUD de vehículos desarrollado con **Java 21**, **Spring Boot 4.0.8**, **Spring Data JPA** y **MySQL**, instrumentado para **Evaluación Parcial N°3 (DOY0101 — Ingeniería DevOps)**.

## Stack y Observabilidad

- **API REST & Swagger**: `http://localhost:9004/swagger-ui.html`
- **Health Probes (Actuator)**: `http://localhost:9004/actuator/health` (`/liveness` y `/readiness`)
- **Métricas Prometheus (Micrometer)**: `http://localhost:9004/actuator/prometheus`
- **Logging Estructurado (ECS JSON)**: configurable mediante `LOG_FORMAT=ecs` (por defecto)
- **Prometheus**: `http://localhost:9090` (con reglas de alerta en [`observability/prometheus/alerts.yml`](observability/prometheus/alerts.yml))
- **Grafana**: `http://localhost:3000` (credenciales locales por defecto `admin` / `admin`, dashboard pre-cargado)

## Ejecución local con Docker Compose

```bash
docker compose up -d --build
```

Para detener y limpiar volúmenes:

```bash
docker compose down -v
```

## Pruebas, Cobertura y Auditoría

```bash
./mvnw clean verify
chmod +x scripts/compliance-audit.sh && ./scripts/compliance-audit.sh
```

## Documentación Técnica (EP3)

Ver el detalle completo de arquitectura, integración en el pipeline CI/CD, decisiones técnicas, políticas de cumplimiento y guía de configuración en [`docs/EP3_DOCUMENTACION.md`](docs/EP3_DOCUMENTACION.md).
