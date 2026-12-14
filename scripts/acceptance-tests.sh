#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://localhost:9004}"
TMP_BODY="$(mktemp)"
trap 'rm -f "$TMP_BODY"' EXIT

echo "=== Iniciando pruebas de aceptación E2E contra ${BASE_URL} ==="

assert_status() {
  local expected="$1"
  local actual="$2"
  local label="$3"
  if [ "$actual" != "$expected" ]; then
    echo "[FAIL] ${label}: HTTP esperado=${expected}, obtenido=${actual}" >&2
    if [ -s "$TMP_BODY" ]; then
      cat "$TMP_BODY" >&2
      echo "" >&2
    fi
    exit 1
  fi
  echo "[PASS] ${label} (HTTP ${actual})"
}

# 1. Health check UP
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" "${BASE_URL}/actuator/health")
assert_status "200" "$STATUS" "GET /actuator/health"
grep -q '"status":"UP"' "$TMP_BODY" || { echo "[FAIL] /actuator/health no reporta status UP" >&2; exit 1; }

# 2. Métricas Prometheus
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" "${BASE_URL}/actuator/prometheus")
assert_status "200" "$STATUS" "GET /actuator/prometheus"
grep -q "jvm_memory_used_bytes" "$TMP_BODY" || { echo "[FAIL] /actuator/prometheus sin métricas JVM" >&2; exit 1; }

# 3. Crear vehículo (POST -> 201)
PATENTE="EFT$(date +%s | tail -c 4)"
CREATE_PAYLOAD=$(cat <<EOF
{"patente":"${PATENTE}","marca":"Toyota","modelo":"Corolla","anio":2024,"color":"Azul","tipo":"Sedan","disponible":true}
EOF
)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" \
  -X POST "${BASE_URL}/api/v1/vehiculos" \
  -H "Content-Type: application/json" \
  -d "$CREATE_PAYLOAD")
assert_status "201" "$STATUS" "POST /api/v1/vehiculos"
CREATED_ID="$(jq -r '.id' "$TMP_BODY")"
if [ -z "$CREATED_ID" ] || [ "$CREATED_ID" = "null" ]; then
  echo "[FAIL] POST no retornó id válido" >&2
  exit 1
fi

# 4. Listar vehículos (GET -> 200)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" "${BASE_URL}/api/v1/vehiculos")
assert_status "200" "$STATUS" "GET /api/v1/vehiculos"
grep -q "\"${PATENTE}\"" "$TMP_BODY" || { echo "[FAIL] Patente ${PATENTE} no aparece en listado" >&2; exit 1; }

# 5. Consultar por ID (GET/{id} -> 200)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" "${BASE_URL}/api/v1/vehiculos/${CREATED_ID}")
assert_status "200" "$STATUS" "GET /api/v1/vehiculos/${CREATED_ID}"

# 6. Actualizar vehículo (PUT/{id} -> 200)
UPDATE_PAYLOAD=$(cat <<EOF
{"patente":"${PATENTE}","marca":"Toyota","modelo":"Corolla","anio":2024,"color":"Verde","tipo":"Sedan","disponible":true}
EOF
)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" \
  -X PUT "${BASE_URL}/api/v1/vehiculos/${CREATED_ID}" \
  -H "Content-Type: application/json" \
  -d "$UPDATE_PAYLOAD")
assert_status "200" "$STATUS" "PUT /api/v1/vehiculos/${CREATED_ID}"
grep -q '"Verde"' "$TMP_BODY" || { echo "[FAIL] PUT no actualizó color a Verde" >&2; exit 1; }

# 7. Eliminar vehículo (DELETE/{id} -> 204)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" \
  -X DELETE "${BASE_URL}/api/v1/vehiculos/${CREATED_ID}")
assert_status "204" "$STATUS" "DELETE /api/v1/vehiculos/${CREATED_ID}"

# 8. Consulta de recurso inexistente (GET/999999 -> 404)
STATUS=$(curl -sS -o "$TMP_BODY" -w "%{http_code}" "${BASE_URL}/api/v1/vehiculos/999999")
assert_status "404" "$STATUS" "GET /api/v1/vehiculos/999999"

echo "=== Todas las pruebas de aceptación E2E pasaron exitosamente ==="
