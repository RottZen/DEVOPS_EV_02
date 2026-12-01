## Descripción del cambio
<!-- Describa brevemente qué cambia este Pull Request y por qué -->

## Checklist de Cumplimiento (DOY0101 - EP3)
- [ ] Las pruebas unitarias pasan (`mvn clean verify`) y cumplen la cobertura mínima (>= 70%).
- [ ] No existen credenciales ni secretos hardcodeados en el código o manifiestos.
- [ ] Los endpoints de observabilidad (`/actuator/health` y `/actuator/prometheus`) siguen operativos.
- [ ] La auditoría automática (`scripts/compliance-audit.sh`) y el escaneo de seguridad (Snyk / Trivy) pasan sin fallas críticas.
- [ ] La documentación técnica fue actualizada si cambió el flujo del pipeline o arquitectura.
