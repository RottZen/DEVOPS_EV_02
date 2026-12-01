#!/usr/bin/env bash
set -euo pipefail

: "${AWS_REGION:=us-east-1}"
: "${ECS_CLUSTER:?Debe definir ECS_CLUSTER}"
: "${ECS_SERVICE:?Debe definir ECS_SERVICE}"
: "${IMAGE_URI:?Debe definir IMAGE_URI}"
: "${CLOUDWATCH_DASHBOARD_NAME:=doy0101-ms-vehiculos}"
: "${DB_PASSWORD:=VehiculosEcs2026!}"

AWS_REGION="$(printf '%s' "$AWS_REGION" | tr -d '\r\n[:space:]')"
ECS_CLUSTER="$(printf '%s' "$ECS_CLUSTER" | tr -d '\r\n[:space:]')"
ECS_SERVICE="$(printf '%s' "$ECS_SERVICE" | tr -d '\r\n[:space:]')"
IMAGE_URI="$(printf '%s' "$IMAGE_URI" | tr -d '\r\n[:space:]')"
CLOUDWATCH_DASHBOARD_NAME="$(printf '%s' "$CLOUDWATCH_DASHBOARD_NAME" | tr -d '\r\n[:space:]')"

AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
RENDERED_TASK_DEF="$(mktemp)"
trap 'rm -f "$RENDERED_TASK_DEF"' EXIT

sed -e "s|<AWS_ACCOUNT_ID>|${AWS_ACCOUNT_ID}|g" \
    -e "s|<IMAGE_URI>|${IMAGE_URI}|g" \
    -e "s|<DB_PASSWORD>|${DB_PASSWORD}|g" \
    infra/ecs/task-definition.json > "$RENDERED_TASK_DEF"

echo "1. Asegurando grupo de logs /ecs/ms-vehiculos..."
aws logs create-log-group --log-group-name "/ecs/ms-vehiculos" --region "$AWS_REGION" 2>/dev/null || true

echo "2. Asegurando clúster ECS ${ECS_CLUSTER} con Container Insights..."
CLUSTER_STATUS="$(aws ecs describe-clusters --clusters "$ECS_CLUSTER" --region "$AWS_REGION" --query 'clusters[0].status' --output text 2>/dev/null || echo 'MISSING')"
if [ "$CLUSTER_STATUS" != "ACTIVE" ]; then
  aws ecs create-cluster \
    --cluster-name "$ECS_CLUSTER" \
    --settings name=containerInsights,value=enabled \
    --region "$AWS_REGION" > /dev/null
else
  aws ecs update-cluster-settings \
    --cluster "$ECS_CLUSTER" \
    --settings name=containerInsights,value=enabled \
    --region "$AWS_REGION" > /dev/null || true
fi

echo "3. Asegurando VPC predeterminada, subredes y Security Group..."
VPC_ID="$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query 'Vpcs[0].VpcId' --output text --region "$AWS_REGION")"
SUBNETS="$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=${VPC_ID}" --query 'Subnets[0:2].SubnetId' --output text --region "$AWS_REGION" | tr '\t' ',')"
SG_ID="$(aws ec2 describe-security-groups --filters "Name=group-name,Values=ms-vehiculos-sg" "Name=vpc-id,Values=${VPC_ID}" --query 'SecurityGroups[0].GroupId' --output text --region "$AWS_REGION" 2>/dev/null || echo 'None')"
if [ -z "$SG_ID" ] || [ "$SG_ID" = "None" ]; then
  SG_ID="$(aws ec2 create-security-group \
    --group-name "ms-vehiculos-sg" \
    --description "SG ms-vehiculos EP3 puerto 9004" \
    --vpc-id "$VPC_ID" \
    --region "$AWS_REGION" \
    --query 'GroupId' \
    --output text)"
fi
aws ec2 authorize-security-group-ingress \
  --group-id "$SG_ID" \
  --protocol tcp \
  --port 9004 \
  --cidr 0.0.0.0/0 \
  --region "$AWS_REGION" 2>/dev/null || true

echo "4. Registrando nueva Task Definition en ECS..."
TASK_DEF_ARN="$(aws ecs register-task-definition \
  --region "$AWS_REGION" \
  --cli-input-json "file://${RENDERED_TASK_DEF}" \
  --query 'taskDefinition.taskDefinitionArn' \
  --output text)"

echo "5. Creando o actualizando servicio ${ECS_SERVICE}..."
SERVICE_STATUS="$(aws ecs describe-services --cluster "$ECS_CLUSTER" --services "$ECS_SERVICE" --region "$AWS_REGION" --query 'services[0].status' --output text 2>/dev/null || echo 'MISSING')"
if [ "$SERVICE_STATUS" = "ACTIVE" ]; then
  aws ecs update-service \
    --region "$AWS_REGION" \
    --cluster "$ECS_CLUSTER" \
    --service "$ECS_SERVICE" \
    --task-definition "$TASK_DEF_ARN" \
    --force-new-deployment > /dev/null
else
  aws ecs create-service \
    --region "$AWS_REGION" \
    --cluster "$ECS_CLUSTER" \
    --service-name "$ECS_SERVICE" \
    --task-definition "$TASK_DEF_ARN" \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[${SUBNETS}],securityGroups=[${SG_ID}],assignPublicIp=ENABLED}" > /dev/null
fi

echo "6. Esperando estabilización del servicio ECS..."
aws ecs wait services-stable \
  --region "$AWS_REGION" \
  --cluster "$ECS_CLUSTER" \
  --services "$ECS_SERVICE"

echo "7. Obteniendo IP pública de la tarea activa..."
TASK_ARN="$(aws ecs list-tasks --cluster "$ECS_CLUSTER" --service-name "$ECS_SERVICE" --desired-status RUNNING --region "$AWS_REGION" --query 'taskArns[0]' --output text)"
if [ -n "$TASK_ARN" ] && [ "$TASK_ARN" != "None" ]; then
  ENI_ID="$(aws ecs describe-tasks --cluster "$ECS_CLUSTER" --tasks "$TASK_ARN" --region "$AWS_REGION" --query "tasks[0].attachments[0].details[?name=='networkInterfaceId'].value | [0]" --output text)"
  PUBLIC_IP="$(aws ec2 describe-network-interfaces --network-interface-ids "$ENI_ID" --region "$AWS_REGION" --query 'NetworkInterfaces[0].Association.PublicIp' --output text)"
  echo "$PUBLIC_IP" > /tmp/ecs_public_ip.txt
  echo "Servicio accesible en http://${PUBLIC_IP}:9004"
fi

echo "8. Publicando dashboard CloudWatch: ${CLOUDWATCH_DASHBOARD_NAME}..."
aws cloudwatch put-dashboard \
  --region "$AWS_REGION" \
  --dashboard-name "$CLOUDWATCH_DASHBOARD_NAME" \
  --dashboard-body "file://observability/cloudwatch/dashboard-ms-vehiculos.json" > /dev/null

echo "Despliegue ECS y actualización de dashboard completados."
