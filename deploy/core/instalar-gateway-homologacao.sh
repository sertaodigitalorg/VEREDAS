#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() { echo "$*" >&2; exit 1; }
[[ $# == 4 ]] || fail 'Uso: instalar-gateway-homologacao.sh DIRETORIO_ATIVO GATEWAY_IMAGE_ID PROJETO ATIVAR-GATEWAY'
target=$1
gateway_image=$2
project=$3
confirmation=$4
source_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

[[ $target == /* && $gateway_image =~ ^sha256:[0-9a-f]{64}$ &&
   $project =~ ^[a-z0-9][a-z0-9_-]*$ && $confirmation == ATIVAR-GATEWAY ]] || fail 'Argumentos inválidos.'
[[ -d $target && ! -L $target && $(realpath -e -- "$target") == "$target" ]] || fail 'Diretório ativo inválido.'
[[ $(stat -c '%u' -- "$target") == "$(id -u)" ]] || fail 'Diretório ativo deve pertencer ao operador.'
target_mode=$(stat -c '%a' -- "$target")
(( (8#$target_mode & 8#022) == 0 )) || fail 'Diretório ativo gravável por outros usuários.'

for command in awk chmod cp curl cut date dirname docker flock grep id install mkdir mv paste pgrep realpath rm rmdir sed sha256sum stat sync tr wc; do
  command -v "$command" > /dev/null || fail "Comando necessário ausente: $command"
done
docker compose version > /dev/null 2>&1 || fail 'Comando necessário ausente: Docker Compose'

exec 8>"$target/.publicacao.lock"
flock -w 300 8

env_file=$target/homologacao.env
[[ -f $env_file && ! -L $env_file && $(stat -c '%u:%a' -- "$env_file") == "$(id -u):600" ]] || fail 'homologacao.env deve ser arquivo protegido com modo 0600.'
[[ ! -e $target/publicacao-state/active && ! -L $target/publicacao-state/active ]] || fail 'Há transação de publicação pendente.'
[[ ! -e $target/gateway-state ]] || fail 'Gateway-state já existe; transição inicial não aplicável.'

assets=(
  compose.yaml compose.gateway.yaml gateway-homologacao.conf
  operacoes-homologacao.sh orquestrar-homologacao.sh backup-frio.sh
  verificar-migracoes.sh publicar-homologacao.sh identidade-operacional.sh
  instalar-gateway-homologacao.sh
)
for file in "${assets[@]}"; do
  [[ -f $source_dir/$file && ! -L $source_dir/$file ]] || fail "Arquivo do pacote ausente: $file"
done

docker image inspect "$gateway_image" > /dev/null || fail 'Imagem revisada do gateway ausente.'
[[ $(docker image inspect --format '{{.Id}}' "$gateway_image") == "$gateway_image" ]] || fail 'ID da imagem do gateway divergente.'

parse_env() {
  local key=$1 value count
  count=$(grep -c "^${key}=" -- "$env_file" || true)
  (( count <= 1 )) || fail "Configuração ambígua: $key ocorre mais de uma vez no arquivo de ambiente."
  value=$(grep -E "^${key}=" "$env_file" | cut -d= -f2- || true)
  value=${value%\"}; value=${value#\"}; value=${value%\'}; value=${value#\'}
  printf '%s' "$value"
}
core_port=$(parse_env GATEWAY_HTTP_PORT)
public_origin=$(parse_env PUBLIC_ORIGIN)
frontend_network=$(parse_env HOMOLOGACAO_FRONTEND_NETWORK)
backend_network=$(parse_env HOMOLOGACAO_BACKEND_NETWORK)
expected_db_volume=$(parse_env HOMOLOGACAO_DB_VOLUME)
expected_files_volume=$(parse_env HOMOLOGACAO_CHECKLIST_VOLUME)
parse_env GATEWAY_IMAGE > /dev/null
if ! [[ $core_port =~ ^[0-9]{2,5}$ ]]; then
  fail 'GATEWAY_HTTP_PORT inválida.'
fi
if (( 10#$core_port < 1 || 10#$core_port > 65535 )); then
  fail 'GATEWAY_HTTP_PORT inválida.'
fi
[[ -z $public_origin || $public_origin =~ ^https://[^/?#@]+$ || $public_origin =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'PUBLIC_ORIGIN inválida.'
[[ $frontend_network =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_FRONTEND_NETWORK inválida ou ausente.'
[[ $backend_network =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_BACKEND_NETWORK inválida ou ausente.'
[[ $frontend_network != "$backend_network" ]] || fail 'As redes frontend e backend devem ser distintas.'
[[ $expected_db_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_DB_VOLUME inválido ou ausente.'
[[ $expected_files_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_CHECKLIST_VOLUME inválido ou ausente.'
[[ $expected_db_volume != "$expected_files_volume" ]] || fail 'Os volumes de banco e checklists devem ser distintos.'

find_service() {
  local service=$1 ids
  ids=$(docker ps -aq \
    --filter "label=com.docker.compose.project=$project" \
    --filter "label=com.docker.compose.service=$service")
  [[ $(wc -w <<< "$ids") == 1 ]] || fail "Serviço ativo não identificado unicamente: $service"
  printf '%s' "$ids"
}
running() { [[ $(docker inspect --format '{{.State.Running}}' "$1" 2>/dev/null || true) == true ]]; }
core=$(find_service core-web)
db=$(find_service db)
gateway_ids=$(docker ps -aq --filter "label=com.docker.compose.project=$project" --filter 'label=com.docker.compose.service=gateway')
if [[ -n $gateway_ids ]]; then
  fail 'Gateway já existe; transição inicial não aplicável.'
fi
if ! running "$core" || ! running "$db"; then fail 'Core e PostgreSQL devem estar ativos.'; fi

previous_image=$(docker inspect --format '{{.Image}}' "$core")
postgres_image=$(docker inspect --format '{{.Image}}' "$db")
db_volume=$(docker inspect --format '{{range .Mounts}}{{if eq .Destination "/var/lib/postgresql/data"}}{{.Name}}{{end}}{{end}}' "$db")
files_volume=$(docker inspect --format '{{range .Mounts}}{{if eq .Destination "/app/var/private/driver-checklists"}}{{.Name}}{{end}}{{end}}' "$core")
[[ $db_volume == "${project}_postgres_data" && $files_volume == "${project}_checklist_uploads" ]] ||
  fail 'Volumes ativos não correspondem aos nomes reversíveis da topologia anterior.'
[[ $db_volume == "$expected_db_volume" && $files_volume == "$expected_files_volume" ]] ||
  fail 'Volumes configurados divergem dos mounts ativos; transição bloqueada.'
[[ $(docker port "$core" 80/tcp) == "127.0.0.1:$core_port" ]] || fail 'Core anterior não publica exclusivamente na porta loopback esperada.'
[[ -z $(docker port "$db" 5432/tcp 2>/dev/null) ]] || fail 'PostgreSQL anterior publica porta no host.'
[[ $(curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port/health") == 200 ]] ||
  fail 'Core anterior não está saudável pela porta pública.'

allowed=" $(docker inspect --format '{{.Name}}' "$core" "$db" | tr -d '/' | paste -sd' ' -) "
old_network="${project}_default"
for name in $(docker network inspect "$old_network" --format '{{range .Containers}}{{.Name}} {{end}}'); do
  [[ $allowed == *" $name "* ]] || fail "Container desconhecido na rede anterior: $name"
done

timestamp=$(date -u +%Y%m%dT%H%M%SZ)
backup=$target/.gateway-transition-backup-$timestamp-$$
managed=("${assets[@]}" homologacao.env homologacao-operacoes.conf migracoes-reversiveis.txt)
transition_started=false
changes_started=false
stage=

cleanup_stage() {
  [[ -n $stage && -d $stage && ! -L $stage ]] || return 0
  local file
  for file in "${assets[@]}"; do rm -f -- "$stage/$file"; done
  rmdir -- "$stage"
}
cleanup_unused_backup() {
  [[ -d $backup && ! -L $backup ]] || return 0
  local file
  for file in "${managed[@]}" previous-image postgres-image db-volume checklist-volume present absent; do
    rm -f -- "$backup/$file"
  done
  rmdir -- "$backup"
}
rollback() {
  local result=$? restore_failed=false file
  trap - EXIT
  trap '' INT TERM
  set +e
  cleanup_stage
  rm -f -- "$target/homologacao.env.gateway-new"
  if [[ $changes_started == true ]]; then
    rm -f -- "$target/gateway-state/open" "$target/gateway-state/open.new"
    if [[ $transition_started == true ]]; then
      CORE_IMAGE="$previous_image" GATEWAY_IMAGE="$gateway_image" \
        HOMOLOGACAO_DB_VOLUME="$db_volume" HOMOLOGACAO_CHECKLIST_VOLUME="$files_volume" \
        docker compose --project-name "$project" --env-file "$target/homologacao.env" \
          -f "$target/compose.yaml" -f "$target/compose.gateway.yaml" down --remove-orphans > /dev/null 2>&1 || true
    fi
    while IFS= read -r file; do
      cp -p -- "$backup/$file" "$target/$file" || restore_failed=true
    done < "$backup/present"
    while IFS= read -r file; do
      rm -f -- "$target/$file" || restore_failed=true
    done < "$backup/absent"
    rm -f -- "$target/gateway-state/open" "$target/gateway-state/open.new"
    rmdir -- "$target/gateway-state" 2>/dev/null || true
    sync -f "$target" || restore_failed=true
  else
    cleanup_unused_backup || true
  fi
  if [[ $restore_failed == true ]]; then
    echo "Rollback dos arquivos falhou; mantenha o acesso bloqueado e preserve $backup." >&2
    exit 1
  fi
  if [[ $transition_started == true ]]; then
    CORE_IMAGE="$previous_image" docker compose --project-name "$project" \
      --env-file "$target/homologacao.env" -f "$target/compose.yaml" \
      up -d --wait --wait-timeout 150 db core-web > /dev/null || {
        echo "Rollback automático falhou; mantenha o acesso bloqueado e preserve $backup." >&2
        exit 1
      }
    if [[ $(curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port/health") != 200 ]]; then
      echo "Rollback iniciou a topologia anterior, mas a saúde não foi confirmada; preserve $backup." >&2
      exit 1
    fi
    echo "Transição revertida para a topologia anterior; backup preservado em $backup." >&2
  elif [[ $changes_started == true ]]; then
    echo "Arquivos anteriores restaurados antes da troca da topologia; backup preservado em $backup." >&2
  fi
  exit "$result"
}
trap rollback EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -- "$backup"
chmod 700 "$backup"
printf '%s\n' "$previous_image" > "$backup/previous-image"
printf '%s\n' "$postgres_image" > "$backup/postgres-image"
printf '%s\n' "$db_volume" > "$backup/db-volume"
printf '%s\n' "$files_volume" > "$backup/checklist-volume"

for file in "${managed[@]}"; do
  if [[ -e $target/$file || -L $target/$file ]]; then
    [[ -f $target/$file && ! -L $target/$file ]] || fail "Arquivo ativo inválido: $file"
    cp -p -- "$target/$file" "$backup/$file"
    printf '%s\n' "$file" >> "$backup/present"
  else
    printf '%s\n' "$file" >> "$backup/absent"
  fi
done
# O diretório 0700 protege as cópias. Mantenha os modos originais para cp -p no rollback.
sync -f "$backup"

stage=$target/.gateway-transition-stage-$$
mkdir -- "$stage"
chmod 700 "$stage"
for file in "${assets[@]}"; do
  mode=600
  [[ $file == *.sh ]] && mode=700
  install -m "$mode" -- "$source_dir/$file" "$stage/$file"
done
changes_started=true
for file in "${assets[@]}"; do mv -f -- "$stage/$file" "$target/$file"; done
rmdir -- "$stage"
stage=

env_new=$target/homologacao.env.gateway-new
grep -v '^GATEWAY_IMAGE=' "$target/homologacao.env" > "$env_new"
printf 'GATEWAY_IMAGE=%s\n' "$gateway_image" >> "$env_new"
chmod 600 "$env_new"
mv -f -- "$env_new" "$target/homologacao.env"
printf 'PROJECT_NAME=%s\nENV_FILE=homologacao.env\nGATEWAY_STATE_DIR=gateway-state\nREVERSIBLE_FILE=migracoes-reversiveis.txt\n' "$project" > "$target/homologacao-operacoes.conf"
chmod 600 "$target/homologacao-operacoes.conf"
: > "$target/migracoes-reversiveis.txt"
chmod 600 "$target/migracoes-reversiveis.txt"
mkdir -- "$target/gateway-state"
chmod 755 "$target/gateway-state"
sync -f "$target"

# Um processo que abriu o publicador antes da troca ainda executaria o código antigo
# depois de obter a trava. A transição só avança quando nenhum publicador preexistente existe.
while IFS= read -r pid; do
  [[ -z $pid || $pid == "$$" ]] && continue
  fail "Publicador já iniciado (PID $pid); transição recusada e topologia preservada."
done < <(pgrep -f "(^|[[:space:]])(bash[[:space:]]+)?$target/publicar-homologacao\.sh([[:space:]]|$)" || true)

compose_new=(docker compose --project-name "$project" --env-file "$target/homologacao.env" \
  -f "$target/compose.yaml" -f "$target/compose.gateway.yaml")
CORE_IMAGE="$previous_image" HOMOLOGACAO_DB_VOLUME="$db_volume" HOMOLOGACAO_CHECKLIST_VOLUME="$files_volume" \
  "${compose_new[@]}" config --quiet
docker run --pull never --rm --network none \
  --mount "type=bind,source=$target/gateway-homologacao.conf,destination=/etc/nginx/conf.d/default.conf,readonly" \
  --mount "type=bind,source=$target/gateway-state,destination=/var/run/veredas,readonly" \
  "$gateway_image" nginx -t > /dev/null

transition_started=true
docker stop -t 30 "$core" > /dev/null
CORE_IMAGE="$previous_image" HOMOLOGACAO_DB_VOLUME="$db_volume" HOMOLOGACAO_CHECKLIST_VOLUME="$files_volume" \
  "${compose_new[@]}" up -d --wait --wait-timeout 150 db core-web gateway

core=$(find_service core-web)
db=$(find_service db)
gateway=$(find_service gateway)
if ! running "$core" || ! running "$db" || ! running "$gateway"; then fail 'Topologia nova não ficou ativa.'; fi
[[ $(docker inspect --format '{{.Image}}' "$core") == "$previous_image" ]] || fail 'Imagem do Core mudou durante a transição.'
[[ $(docker inspect --format '{{.Image}}' "$db") == "$postgres_image" ]] || fail 'Imagem PostgreSQL mudou durante a transição.'
[[ $(docker inspect --format '{{.Image}}' "$gateway") == "$gateway_image" ]] || fail 'Imagem do gateway divergente.'
for container in "$core" "$db"; do
  bindings=$(docker inspect --format '{{json .HostConfig.PortBindings}}' "$container")
  [[ $bindings == '{}' || $bindings == null ]] || fail 'Core ou PostgreSQL continuou com porta publicada.'
done
[[ $(docker port "$gateway" 80/tcp) == "127.0.0.1:$core_port" ]] || fail 'Gateway não assumiu a porta loopback esperada.'
[[ $(curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port/health") == 503 ]] ||
  fail 'Gateway não iniciou fechado com HTTP 503.'
grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"' < <(docker exec "$gateway" wget -qO- http://127.0.0.1:8081/health) || fail 'Sonda privada de saúde falhou.'
docker exec "$gateway" wget -qO- http://127.0.0.1:8081/pt_BR/login > /dev/null || fail 'Sonda privada de login falhou.'

allowed=" $(docker inspect --format '{{.Name}}' "$core" "$db" "$gateway" | tr -d '/' | paste -sd' ' -) "
for name in $(docker network inspect "$backend_network" --format '{{range .Containers}}{{.Name}} {{end}}'); do
  [[ $allowed == *" $name "* ]] || fail "Cliente desconhecido na rede backend: $name"
done

printf 'open\n' > "$target/gateway-state/open.new"
chmod 644 "$target/gateway-state/open.new"
sync -f "$target/gateway-state/open.new"
mv -f -- "$target/gateway-state/open.new" "$target/gateway-state/open"
sync -f "$target/gateway-state"
[[ $(curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port/health") == 200 ]] || fail 'Gateway não liberou a saúde pública.'
[[ $(curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port/pt_BR/login") == 200 ]] || fail 'Gateway não liberou o login público.'
if [[ -n $public_origin ]]; then
  [[ $public_origin =~ ^https://[^/?#@]+$ || $public_origin =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'PUBLIC_ORIGIN inválida.'
  grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"' < <(curl -fsS --connect-timeout 10 --max-time 20 "$public_origin/health") || fail 'Saúde pela origem pública não confirmada.'
  [[ $(curl -fsS --connect-timeout 10 --max-time 20 -o /dev/null -w '%{http_code}' "$public_origin/pt_BR/login") == 200 ]] || fail 'Login pela origem pública não confirmado.'
fi

trap - EXIT INT TERM
echo "Gateway ativado com Core e banco preservados; backup pré-transição em $backup."
