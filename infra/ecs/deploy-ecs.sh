#!/usr/bin/env bash
set -euo pipefail

: "${AWS_REGION:=us-east-1}"
: "${ECS_CLUSTER:?Debe definir ECS_CLUSTER}"
: "${ECS_SERVICE:?Debe definir ECS_SERVICE}"
: "${IMAGE_URI:?Debe definir IMAGE_URI}"
: "${CLOUDWATCH_DASHBOARD_NAME:=doy0101-ms-vehiculos}"

AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
RENDERED_TASK_DEF="$(mktemp)"
trap 'rm -f "$RENDERED_TASK_DEF"' EXIT

sed -e "s|<AWS_ACCOUNT_ID>|${AWS_ACCOUNT_ID}|g" \
    -e "s|<IMAGE_URI>|${IMAGE_URI}|g" \
    infra/ecs/task-definition.json > "$RENDERED_TASK_DEF"

echo "Registrando nueva Task Definition en ECS..."
TASK_DEF_ARN="$(aws ecs register-task-definition \
  --region "$AWS_REGION" \
  --cli-input-json "file://${RENDERED_TASK_DEF}" \
  --query 'taskDefinition.taskDefinitionArn' \
  --output text)"

echo "Actualizando servicio ${ECS_SERVICE} en cluster ${ECS_CLUSTER} con ${TASK_DEF_ARN}..."
aws ecs update-service \
  --region "$AWS_REGION" \
  --cluster "$ECS_CLUSTER" \
  --service "$ECS_SERVICE" \
  --task-definition "$TASK_DEF_ARN" \
  --force-new-deployment > /dev/null

echo "Esperando estabilizacion del servicio ECS..."
aws ecs wait services-stable \
  --region "$AWS_REGION" \
  --cluster "$ECS_CLUSTER" \
  --services "$ECS_SERVICE"

echo "Publicando dashboard CloudWatch: ${CLOUDWATCH_DASHBOARD_NAME}..."
aws cloudwatch put-dashboard \
  --region "$AWS_REGION" \
  --dashboard-name "$CLOUDWATCH_DASHBOARD_NAME" \
  --dashboard-body "file://observability/cloudwatch/dashboard-ms-vehiculos.json" > /dev/null

echo "Despliegue ECS y actualizacion de dashboard completados."
