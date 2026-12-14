#!/usr/bin/env bash
set -euo pipefail

REPORT_FILE="audit-report.md"
FAILURES=0

{
  echo "# Reporte de Auditoría y Cumplimiento Automático (IE5 / IE6)"
  echo ""
  echo "| Control | Estado | Detalle |"
  echo "|---|---|---|"
} > "$REPORT_FILE"

pass_check() {
  local control="$1"
  local detail="$2"
  echo "| ${control} | PASS | ${detail} |" >> "$REPORT_FILE"
  echo "[PASS] ${control}: ${detail}"
}

fail_check() {
  local control="$1"
  local detail="$2"
  echo "| ${control} | FAIL | ${detail} |" >> "$REPORT_FILE"
  echo "[FAIL] ${control}: ${detail}" >&2
  FAILURES=$((FAILURES + 1))
}

# 1. Detección de secretos o credenciales hardcodeadas
if grep -rnE "AKIA[0-9A-Z]{16}|BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY" src/ infra/ observability/ 2>/dev/null; then
  fail_check "Secretos en código/infra" "Se detectaron posibles llaves privadas o AWS Access Keys expuestas."
elif grep -rnE "^[[:space:]]*password:[[:space:]]*[^$\{#[:space:]].*" src/main/resources/application*.yml 2>/dev/null; then
  fail_check "Credenciales en application.yml" "Se detectó una contraseña literal sin variable de entorno (\${...})."
else
  pass_check "Secretos y credenciales" "Sin llaves privadas, AWS keys ni contraseñas literales en src/ o infra/."
fi

# 2. Cumplimiento de Dockerfile
DOCKERFILE_ISSUES=""
grep -q "AS builder" Dockerfile || DOCKERFILE_ISSUES="${DOCKERFILE_ISSUES}falta multi-stage (AS builder); "
grep -qE "^USER[[:space:]]+" Dockerfile || DOCKERFILE_ISSUES="${DOCKERFILE_ISSUES}falta USER no-root; "
grep -q "^HEALTHCHECK" Dockerfile || DOCKERFILE_ISSUES="${DOCKERFILE_ISSUES}falta HEALTHCHECK; "
if grep -qE "^FROM[[:space:]]+[^[:space:]]+:latest" Dockerfile; then
  DOCKERFILE_ISSUES="${DOCKERFILE_ISSUES}usa etiqueta :latest en FROM; "
fi

if [ -z "$DOCKERFILE_ISSUES" ]; then
  pass_check "Hardening Dockerfile" "Multi-stage, usuario no-root, HEALTHCHECK y versiones fijadas presentes."
else
  fail_check "Hardening Dockerfile" "$DOCKERFILE_ISSUES"
fi

# 3. Cumplimiento de manifiestos Kubernetes
K8S_FILE="infra/k8s/deployment.yaml"
K8S_ISSUES=""
if [ ! -f "$K8S_FILE" ]; then
  K8S_ISSUES="no existe ${K8S_FILE}; "
else
  grep -q "runAsNonRoot: true" "$K8S_FILE" || K8S_ISSUES="${K8S_ISSUES}falta runAsNonRoot: true; "
  grep -q "livenessProbe:" "$K8S_FILE" || K8S_ISSUES="${K8S_ISSUES}falta livenessProbe; "
  grep -q "readinessProbe:" "$K8S_FILE" || K8S_ISSUES="${K8S_ISSUES}falta readinessProbe; "
  grep -q "limits:" "$K8S_FILE" || K8S_ISSUES="${K8S_ISSUES}faltan resource limits; "
  grep -q 'prometheus.io/scrape: "true"' "$K8S_FILE" || K8S_ISSUES="${K8S_ISSUES}falta anotación prometheus.io/scrape; "
fi

if [ -z "$K8S_ISSUES" ]; then
  pass_check "Políticas Kubernetes" "Deployment cumple runAsNonRoot, probes, limits y scraping Prometheus."
else
  fail_check "Políticas Kubernetes" "$K8S_ISSUES"
fi

# 4. Cumplimiento de Task Definition Amazon ECS
ECS_FILE="infra/ecs/task-definition.json"
ECS_ISSUES=""
if [ ! -f "$ECS_FILE" ]; then
  ECS_ISSUES="no existe ${ECS_FILE}; "
else
  grep -q '"awslogs"' "$ECS_FILE" || ECS_ISSUES="${ECS_ISSUES}falta logDriver awslogs; "
  grep -q '"healthCheck"' "$ECS_FILE" || ECS_ISSUES="${ECS_ISSUES}falta healthCheck; "
  grep -q '"FARGATE"' "$ECS_FILE" || ECS_ISSUES="${ECS_ISSUES}falta compatibilidad FARGATE; "
fi

if [ -z "$ECS_ISSUES" ]; then
  pass_check "Políticas Amazon ECS" "Task definition Fargate incluye awslogs y healthCheck."
else
  fail_check "Políticas Amazon ECS" "$ECS_ISSUES"
fi

# 5. Cobertura mínima de pruebas JaCoCo (>= 70%)
JACOCO_XML="target/site/jacoco/jacoco.xml"
if [ -f "$JACOCO_XML" ]; then
  COVERAGE_PCT="$(python3 -c "
import xml.etree.ElementTree as ET
root = ET.parse('$JACOCO_XML').getroot()
for c in root.findall('counter'):
    if c.attrib.get('type') == 'INSTRUCTION':
        missed = int(c.attrib['missed'])
        covered = int(c.attrib['covered'])
        total = missed + covered
        pct = (covered / total * 100.0) if total > 0 else 0.0
        print(f'{pct:.2f}')
        break
")"
  IS_OK="$(python3 -c "print('1' if float('${COVERAGE_PCT}') >= 70.0 else '0')")"
  if [ "$IS_OK" = "1" ]; then
    pass_check "Cobertura JaCoCo (>=70%)" "Cobertura actual de instrucciones: ${COVERAGE_PCT}%."
  else
    fail_check "Cobertura JaCoCo (>=70%)" "Cobertura insuficiente: ${COVERAGE_PCT}% (mínimo requerido: 70%)."
  fi
else
  fail_check "Cobertura JaCoCo (>=70%)" "No se encontró ${JACOCO_XML}; ejecute mvn clean verify antes de auditar."
fi

# 6. Cumplimiento de Service Mesh Istio y Pruebas de Aceptación (EFT IE12 / IE13)
EFT_ISSUES=""
for f in infra/k8s/istio/gateway.yaml infra/k8s/istio/virtualservice.yaml infra/k8s/istio/destinationrule.yaml infra/k8s/istio/telemetry.yaml scripts/acceptance-tests.sh; do
  [ -s "$f" ] || EFT_ISSUES="${EFT_ISSUES}falta ${f}; "
done
grep -q "istio-injection: enabled" infra/k8s/namespace.yaml || EFT_ISSUES="${EFT_ISSUES}falta istio-injection en namespace.yaml; "

if [ -z "$EFT_ISSUES" ]; then
  pass_check "Istio y Pruebas de Aceptación" "Manifiestos Istio, inyección en namespace y script E2E presentes."
else
  fail_check "Istio y Pruebas de Aceptación" "$EFT_ISSUES"
fi

echo "" >> "$REPORT_FILE"
echo "Total de fallas críticas: **${FAILURES}**" >> "$REPORT_FILE"

if [ "$FAILURES" -gt 0 ]; then
  echo "Auditoría de cumplimiento falló con ${FAILURES} incumplimiento(s). Pipeline detenido." >&2
  exit 1
fi

echo "Auditoría de cumplimiento aprobada sin fallas."
