#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
core_image=${CORE_TRANSITION_TEST_IMAGE:-veredas-core-homologacao:54a30fabf57eb08319757eb7672b72f1113934da}
gateway_base=${GATEWAY_TEST_IMAGE:-nginx:1.27-alpine}
postgres_ref=${POSTGRES_TEST_IMAGE:-postgres:16}
for command in docker curl mktemp; do
  command -v "$command" > /dev/null || { echo "Comando ausente: $command" >&2; exit 1; }
done
docker image inspect "$core_image" "$gateway_base" "$postgres_ref" > /dev/null

directory=$(mktemp -d)
install_dir=$directory/install
build_dir=$directory/bad-gateway
mkdir -p "$install_dir" "$build_dir"
chmod 700 "$directory" "$install_dir" "$build_dir"
project="veredas-test-transition-fail-$$"
port=$((20000 + RANDOM % 1000))
db_volume=${project}_postgres_data
files_volume=${project}_checklist_uploads
bad_gateway=veredas-test-gateway-inoperante:$$

base_compose() {
  CORE_IMAGE="$core_image" docker compose --project-name "$project" \
    --env-file "$install_dir/homologacao.env" -f "$install_dir/compose.yaml" "$@"
}
cleanup() {
  local result=$?
  if [[ -f $install_dir/compose.gateway.yaml ]]; then
    gateway_id=$(docker image inspect --format '{{.Id}}' "$bad_gateway" 2>/dev/null || true)
    CORE_IMAGE="$core_image" GATEWAY_IMAGE="${gateway_id:-placeholder}" \
      HOMOLOGACAO_DB_VOLUME="$db_volume" HOMOLOGACAO_CHECKLIST_VOLUME="$files_volume" \
      HOMOLOGACAO_FRONTEND_NETWORK="${project}_frontend" HOMOLOGACAO_BACKEND_NETWORK="${project}_backend" \
      docker compose --project-name "$project" --env-file "$install_dir/homologacao.env" \
        -f "$install_dir/compose.yaml" -f "$install_dir/compose.gateway.yaml" down --remove-orphans > /dev/null 2>&1 || true
  fi
  if [[ -f $install_dir/compose.yaml && -f $install_dir/homologacao.env ]]; then base_compose down -v --remove-orphans > /dev/null 2>&1 || true; fi
  docker volume rm "$db_volume" "$files_volume" > /dev/null 2>&1 || true
  docker network rm "${project}_default" "${project}_frontend" "${project}_backend" > /dev/null 2>&1 || true
  docker image rm "$bad_gateway" > /dev/null 2>&1 || true
  rm -rf -- "$directory"
  trap - EXIT
  exit "$result"
}
trap cleanup EXIT

cat > "$build_dir/entrypoint.sh" <<'ENTRYPOINT'
#!/bin/sh
set -eu
if [ "${1:-}" = nginx ] && [ "${2:-}" = -t ]; then
  exec /docker-entrypoint.sh "$@"
fi
exec sleep 3600
ENTRYPOINT
cat > "$build_dir/Dockerfile" <<DOCKERFILE
FROM $gateway_base
COPY entrypoint.sh /entrypoint.sh
RUN chmod 755 /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]
DOCKERFILE
docker build -q -t "$bad_gateway" "$build_dir" > /dev/null
gateway_id=$(docker image inspect --format '{{.Id}}' "$bad_gateway")

cp "$root/deploy/core/compose.yaml" "$install_dir/compose.yaml"
chmod 600 "$install_dir/compose.yaml"
cat > "$install_dir/publicar-homologacao.sh" <<'OLD'
#!/usr/bin/env bash
echo 'publicador anterior sintetico'
OLD
chmod 755 "$install_dir/publicar-homologacao.sh"
printf '%s\n' \
  "POSTGRES_IMAGE=$postgres_ref" \
  'POSTGRES_PASSWORD=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef' \
  'APP_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef' \
  "PUBLIC_ORIGIN=http://127.0.0.1:$port" \
  "CORE_HTTP_PORT=$port" \
  "GATEWAY_HTTP_PORT=$port" \
  "HOMOLOGACAO_DB_VOLUME=$db_volume" \
  "HOMOLOGACAO_CHECKLIST_VOLUME=$files_volume" \
  "HOMOLOGACAO_FRONTEND_NETWORK=${project}_frontend" \
  "HOMOLOGACAO_BACKEND_NETWORK=${project}_backend" > "$install_dir/homologacao.env"
chmod 600 "$install_dir/homologacao.env"

base_compose up -d --wait --wait-timeout 120 db
base_compose run --rm --no-deps --user www-data -T core-web \
  php bin/console doctrine:schema:create --no-interaction
base_compose up -d --wait --wait-timeout 150 --no-deps core-web
db=$(base_compose ps -q db)
core=$(base_compose ps -q core-web)
docker exec "$db" psql -X -w -U veredas -d veredas -v ON_ERROR_STOP=1 \
  -c "INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Rollback Teste', 'rollback-gateway', 'rollback@example.invalid', 'sintetico', '[]');" > /dev/null
docker exec "$core" sh -c 'printf preservado > /app/var/private/driver-checklists/rollback.txt'

status=0
bash "$root/deploy/core/instalar-gateway-homologacao.sh" \
  "$install_dir" "$gateway_id" "$project" ATIVAR-GATEWAY > "$directory/transition.out" 2>&1 || status=$?
[[ $status != 0 ]] || { echo 'Gateway inoperante deveria provocar rollback.' >&2; exit 1; }
grep -q 'Transição revertida para a topologia anterior' "$directory/transition.out"

core=$(base_compose ps -q core-web)
db=$(base_compose ps -q db)
[[ -n $core && -n $db ]]
[[ $(docker port "$core" 80/tcp) == "127.0.0.1:$port" ]]
[[ $(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/health") == 200 ]]
[[ $(docker exec "$db" psql -X -w -U veredas -d veredas -tAc "SELECT count(*) FROM core_user WHERE username = 'rollback-gateway'") == 1 ]]
[[ $(docker exec "$core" cat /app/var/private/driver-checklists/rollback.txt) == preservado ]]
grep -q 'publicador anterior sintetico' "$install_dir/publicar-homologacao.sh"
[[ $(stat -c '%a' "$install_dir/publicar-homologacao.sh") == 755 ]]
if grep -q '^GATEWAY_IMAGE=' "$install_dir/homologacao.env"; then
  echo 'Rollback manteve GATEWAY_IMAGE no ambiente anterior.' >&2
  exit 1
fi
[[ ! -e $install_dir/gateway-state ]]
[[ -z $(docker ps -aq --filter "label=com.docker.compose.project=$project" --filter 'label=com.docker.compose.service=gateway') ]]

echo 'Falha do gateway: topologia anterior, dados, checklist e publicador restaurados.'
