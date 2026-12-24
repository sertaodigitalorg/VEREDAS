#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
core_image=${CORE_TRANSITION_TEST_IMAGE:-veredas-core-homologacao:54a30fabf57eb08319757eb7672b72f1113934da}
gateway_ref=${GATEWAY_TEST_IMAGE:-nginx:1.27-alpine}
postgres_ref=${POSTGRES_TEST_IMAGE:-postgres:16}
for command in docker curl flock mktemp; do
  command -v "$command" > /dev/null || { echo "Comando ausente: $command" >&2; exit 1; }
done
docker image inspect "$core_image" "$gateway_ref" "$postgres_ref" > /dev/null
gateway_id=$(docker image inspect --format '{{.Id}}' "$gateway_ref")

directory=$(mktemp -d)
install_dir=$directory/install
mkdir -p "$install_dir"
chmod 700 "$directory" "$install_dir"
project="veredas-test-transition-$$"
port=$((19000 + RANDOM % 1000))
db_volume=${project}_postgres_data
files_volume=${project}_checklist_uploads

base_compose() {
  CORE_IMAGE="$core_image" docker compose --project-name "$project" \
    --env-file "$install_dir/homologacao.env" -f "$install_dir/compose.yaml" "$@"
}
overlay_compose() {
  CORE_IMAGE="$core_image" GATEWAY_IMAGE="$gateway_id" \
    HOMOLOGACAO_DB_VOLUME="$db_volume" HOMOLOGACAO_CHECKLIST_VOLUME="$files_volume" \
    HOMOLOGACAO_FRONTEND_NETWORK="${project}_frontend" HOMOLOGACAO_BACKEND_NETWORK="${project}_backend" \
    docker compose --project-name "$project" --env-file "$install_dir/homologacao.env" \
      -f "$install_dir/compose.yaml" -f "$install_dir/compose.gateway.yaml" "$@"
}
cleanup() {
  local result=$?
  if [[ -f $install_dir/compose.gateway.yaml ]]; then overlay_compose down --remove-orphans > /dev/null 2>&1 || true; fi
  if [[ -f $install_dir/compose.yaml && -f $install_dir/homologacao.env ]]; then base_compose down -v --remove-orphans > /dev/null 2>&1 || true; fi
  docker volume rm "$db_volume" "$files_volume" > /dev/null 2>&1 || true
  docker network rm "${project}_default" "${project}_frontend" "${project}_backend" > /dev/null 2>&1 || true
  rm -rf -- "$directory"
  trap - EXIT
  exit "$result"
}
trap cleanup EXIT

cp "$root/deploy/core/compose.yaml" "$install_dir/compose.yaml"
chmod 600 "$install_dir/compose.yaml"
cat > "$install_dir/publicar-homologacao.sh" <<'OLD'
#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ -n ${OLD_PUBLISHER_WAIT:-} ]]; then
  while [[ ! -e $OLD_PUBLISHER_WAIT ]]; do sleep 0.05; done
fi
exec 9>.publicacao.lock
flock -w 300 9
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
old_compose_sha=$(sha256sum "$install_dir/compose.yaml" | cut -d' ' -f1)
old_publisher_sha=$(sha256sum "$install_dir/publicar-homologacao.sh" | cut -d' ' -f1)
old_env_sha=$(sha256sum "$install_dir/homologacao.env" | cut -d' ' -f1)

base_compose up -d --wait --wait-timeout 120 db
base_compose run --rm --no-deps --user www-data -T core-web \
  php bin/console doctrine:schema:create --no-interaction
base_compose up -d --wait --wait-timeout 150 --no-deps core-web
[[ $(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/health") == 200 ]]
db=$(base_compose ps -q db)
core=$(base_compose ps -q core-web)
docker exec "$db" psql -X -w -U veredas -d veredas -v ON_ERROR_STOP=1 \
  -c "INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Transicao Teste', 'transicao-gateway', 'transicao@example.invalid', 'sintetico', '[]');" > /dev/null
docker exec "$core" sh -c 'printf preservado > /app/var/private/driver-checklists/transicao.txt'

assert_files_restored() {
  [[ $(sha256sum "$install_dir/compose.yaml" | cut -d' ' -f1) == "$old_compose_sha" ]]
  [[ $(sha256sum "$install_dir/publicar-homologacao.sh" | cut -d' ' -f1) == "$old_publisher_sha" ]]
  [[ $(sha256sum "$install_dir/homologacao.env" | cut -d' ' -f1) == "$old_env_sha" ]]
  [[ $(stat -c '%a' "$install_dir/compose.yaml") == 600 ]]
  [[ $(stat -c '%a' "$install_dir/publicar-homologacao.sh") == 755 ]]
  [[ $(stat -c '%a' "$install_dir/homologacao.env") == 600 ]]
  local file
  for file in compose.gateway.yaml gateway-homologacao.conf operacoes-homologacao.sh \
    orquestrar-homologacao.sh backup-frio.sh verificar-migracoes.sh identidade-operacional.sh \
    instalar-gateway-homologacao.sh homologacao-operacoes.conf migracoes-reversiveis.txt \
    homologacao.env.gateway-new gateway-state; do
    [[ ! -e $install_dir/$file && ! -L $install_dir/$file ]]
  done
  if compgen -G "$install_dir/.gateway-transition-stage-*" > /dev/null; then
    echo 'Staging temporário permaneceu após rollback.' >&2
    return 1
  fi
  [[ $(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/health") == 200 ]]
}

# Um publicador antigo que já abriu o script, mesmo sem ter chegado ao flock,
# deve fazer a transição recusar e restaurar os arquivos sem tocar na topologia.
old_release=$directory/old-release
OLD_PUBLISHER_WAIT=$old_release bash "$install_dir/publicar-homologacao.sh" > "$directory/old-publisher.out" &
old_process=$!
sleep 0.2
status=0
bash "$root/deploy/core/instalar-gateway-homologacao.sh" \
  "$install_dir" "$gateway_id" "$project" ATIVAR-GATEWAY > "$directory/refused.out" 2>&1 || status=$?
[[ $status != 0 ]] || { echo 'Transição deveria recusar publicador antigo já iniciado.' >&2; exit 1; }
grep -q 'Publicador já iniciado' "$directory/refused.out"
assert_files_restored
: > "$old_release"
wait "$old_process"
grep -q 'publicador anterior sintetico' "$directory/old-publisher.out"

inject_during_move() {
  local mode=$1 expected=$2 fake_dir="$directory/fake-mv-$1" status=0
  mkdir -p "$fake_dir"
  cat > "$fake_dir/mv" <<'FAKE_MV'
#!/usr/bin/env bash
set -euo pipefail
count=0
[[ ! -f $TEST_MV_COUNTER ]] || read -r count < "$TEST_MV_COUNTER"
count=$((count + 1))
printf '%s\n' "$count" > "$TEST_MV_COUNTER"
if [[ $count == 3 ]]; then
  if [[ $TEST_MV_MODE == fail ]]; then exit 97; fi
  "$REAL_MV" "$@"
  kill -TERM "$PPID"
  sleep 0.2
  exit 0
fi
exec "$REAL_MV" "$@"
FAKE_MV
  chmod 700 "$fake_dir/mv"
  TEST_MV_COUNTER="$fake_dir/count" TEST_MV_MODE="$mode" REAL_MV=$(command -v mv) \
    PATH="$fake_dir:$PATH" bash "$root/deploy/core/instalar-gateway-homologacao.sh" \
      "$install_dir" "$gateway_id" "$project" ATIVAR-GATEWAY > "$fake_dir/output" 2>&1 || status=$?
  [[ $status == "$expected" ]] || { cat "$fake_dir/output" >&2; echo "Status inesperado na injeção $mode: $status" >&2; return 1; }
  grep -q 'Arquivos anteriores restaurados antes da troca da topologia' "$fake_dir/output"
  assert_files_restored
}

# Falha de comando e TERM são injetados depois de dois arquivos ativos já terem
# sido substituídos, antes da atualização do ambiente e do gateway-state.
inject_during_move fail 97
inject_during_move term 143

# Simula uma publicação anterior que já detém a trava: a instalação deve aguardar,
# sem alterar arquivos ou topologia, e avançar somente depois da liberação.
lock_ready=$directory/lock-ready
lock_release=$directory/lock-release
(
  exec 9>"$install_dir/.publicacao.lock"
  flock 9
  : > "$lock_ready"
  while [[ ! -e $lock_release ]]; do sleep 0.05; done
) &
lock_process=$!
for _ in $(seq 1 100); do [[ -e $lock_ready ]] && break; sleep 0.05; done
[[ -e $lock_ready ]]
bash "$root/deploy/core/instalar-gateway-homologacao.sh" \
  "$install_dir" "$gateway_id" "$project" ATIVAR-GATEWAY > "$directory/transition.out" 2>&1 &
transition_process=$!
sleep 1
[[ ! -e $install_dir/gateway-state ]] || { echo 'Transição avançou sem obter a trava global.' >&2; exit 1; }
: > "$lock_release"
wait "$lock_process"
wait "$transition_process" || { cat "$directory/transition.out" >&2; exit 1; }
grep -q 'Gateway ativado' "$directory/transition.out"

gateway=$(overlay_compose ps -q gateway)
core=$(overlay_compose ps -q core-web)
db=$(overlay_compose ps -q db)
[[ -n $gateway && -n $core && -n $db ]]
[[ -z $(docker port "$core" 80/tcp 2>/dev/null) ]]
[[ -z $(docker port "$db" 5432/tcp 2>/dev/null) ]]
[[ $(docker port "$gateway" 80/tcp) == "127.0.0.1:$port" ]]
[[ $(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/health") == 200 ]]
[[ $(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/pt_BR/login") == 200 ]]
[[ $(docker exec "$db" psql -X -w -U veredas -d veredas -tAc "SELECT count(*) FROM core_user WHERE username = 'transicao-gateway'") == 1 ]]
[[ $(docker exec "$core" cat /app/var/private/driver-checklists/transicao.txt) == preservado ]]
[[ $(grep -c '^GATEWAY_IMAGE=' "$install_dir/homologacao.env") == 1 ]]
grep -Fxq "GATEWAY_IMAGE=$gateway_id" "$install_dir/homologacao.env"
[[ -f $install_dir/gateway-state/open ]]
[[ -d $install_dir/publicacao-state ]] || true

echo 'Transição inicial: trava, topologia, gateway, dados e checklists preservados.'
