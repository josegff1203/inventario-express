#!/usr/bin/env bash
set -euo pipefail

for name in IMAGE AWS_REGION EC2_INSTANCE_ID GITHUB_SHA; do
  if [ -z "${!name:-}" ]; then echo "Falta $name" >&2; exit 1; fi
done

# Solo se aceptan identificadores sin metacaracteres de shell en el comando remoto.
[[ "$IMAGE" =~ ^[a-zA-Z0-9./:_-]+$ ]]
[[ "$AWS_REGION" =~ ^[a-z0-9-]+$ ]]
[[ "$EC2_INSTANCE_ID" =~ ^i-[a-f0-9]+$ ]]
[[ "$GITHUB_SHA" =~ ^[a-f0-9]{40}$ ]]

command="/usr/local/bin/deploy-inventario '$IMAGE' '$AWS_REGION' '$GITHUB_SHA'"
parameters=$(jq -nc --arg command "$command" '{commands:[$command]}')
command_id=$(aws ssm send-command \
  --instance-ids "$EC2_INSTANCE_ID" \
  --document-name AWS-RunShellScript \
  --comment "Inventario Express $GITHUB_SHA" \
  --parameters "$parameters" \
  --query 'Command.CommandId' --output text)
echo "Comando SSM: $command_id"

status=Pending
for attempt in $(seq 1 60); do
  status=$(aws ssm get-command-invocation --command-id "$command_id" \
    --instance-id "$EC2_INSTANCE_ID" --query Status --output text 2>/dev/null || true)
  case "$status" in
    Success|Failed|Cancelled|TimedOut|Cancelling) break ;;
  esac
  sleep 10
done
aws ssm get-command-invocation --command-id "$command_id" \
  --instance-id "$EC2_INSTANCE_ID" \
  --query '[Status,StandardOutputContent,StandardErrorContent]' --output text
if [ "$status" != Success ]; then
  echo "Despliegue fallido: $status" >&2
  exit 1
fi

public_ip=$(aws ec2 describe-instances --instance-ids "$EC2_INSTANCE_ID" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
if [ -z "$public_ip" ] || [ "$public_ip" = None ]; then
  echo 'La instancia no tiene IP pública' >&2
  exit 1
fi
url="http://$public_ip"
echo "Dirección pública: $url/"
health=$(curl --fail --silent --show-error --retry 12 --retry-delay 5 --max-time 5 "$url/health")
echo "Respuesta /health: $health"
printf '%s' "$health" | jq -e --arg revision "$GITHUB_SHA" \
  '.status == "ok" and .revision == $revision' >/dev/null
curl --fail --silent --show-error --max-time 5 "$url/products"
echo
echo "Versión desplegada: $GITHUB_SHA"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  printf '## Inventario Express\n\n- Aplicación: %s/\n- Commit: `%s`\n- Comando SSM: `%s`\n' \
    "$url" "$GITHUB_SHA" "$command_id" >> "$GITHUB_STEP_SUMMARY"
fi
