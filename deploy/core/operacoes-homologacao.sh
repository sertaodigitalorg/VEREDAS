#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() { echo "$*" >&2; exit 1; }
[[ $# == 5 ]] || fail 'Uso: operacoes-homologacao.sh ETAPA REVISAO IMAGE_ID MANAGER_IMAGE_ID ESTADO'
step=$1
release=$2
candidate=$3
manager_candidate=$4
state=$5
base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
journal=$state/active
[[ $release =~ ^[0-9a-f]{40}$ && $candidate =~ ^sha256:[0-9a-f]{64}$ &&
   $manager_candidate =~ ^sha256:[0-9a-f]{64}$ && $state == /* ]] || fail 'Argumentos inválidos.'
[[ -d $state && ! -L $state && -d $journal && ! -L $journal ]] || fail 'Journal de publicação ausente.'
[[ $(stat -c '%u:%a' -- "$state") == "$(id -u):700" ]] || fail 'Estado deve pertencer ao operador e ter modo 0700.'

project=veredas-homologacao
pwa_project=veredas-pwa-homologacao
env_file=$base/homologacao.env
gateway_state=$base/gateway-state
reversible_file=$base/migracoes-reversiveis.txt
conf=$base/homologacao-operacoes.conf
protected() {
    local file=$1 mode
    [[ -f $file && ! -L $file ]] || fail "Arquivo protegido ausente: $file"
    [[ $(stat -c '%u' -- "$file") == "$(id -u)" ]] || fail "Arquivo deve pertencer ao operador: $file"
    mode=$(stat -c '%a' -- "$file")
    (( (8#$mode & 8#022) == 0 )) || fail "Arquivo gravável por outros usuários: $file"
}
if [[ -e $conf ]]; then
    protected "$conf"
    declare -A seen_config=()
    while IFS='=' read -r key value || [[ -n ${key:-} ]]; do
        [[ -z ${key:-} || $key == \#* ]] && continue
        [[ $key =~ ^[A-Z_]+$ ]] || fail "Chave inválida em homologacao-operacoes.conf: $key"
        [[ -z ${seen_config[$key]:-} ]] || fail "Configuração ambígua: chave duplicada em homologacao-operacoes.conf: $key"
        seen_config[$key]=1
        case $key in
            PROJECT_NAME) project=$value ;;
            ENV_FILE) env_file=$value ;;
            GATEWAY_STATE_DIR) gateway_state=$value ;;
            REVERSIBLE_FILE) reversible_file=$value ;;
            *) fail "Chave desconhecida em homologacao-operacoes.conf: $key" ;;
        esac
    done < "$conf"
fi
[[ $project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail 'Nome de projeto Compose inválido.'
[[ $env_file == /* ]] || env_file=$base/$env_file
case $gateway_state in
    gateway-state|./gateway-state) gateway_state=$base/gateway-state ;;
    "$base/gateway-state") ;;
    *) fail 'GATEWAY_STATE_DIR deve corresponder ao diretório gateway-state montado pelo Compose.' ;;
esac
[[ $reversible_file == /* ]] || reversible_file=$base/$reversible_file
protected "$env_file"
[[ $(stat -c '%a' -- "$env_file") == 600 ]] || fail 'Arquivo de ambiente deve ter modo 0600.'
protected "$base/compose.yaml"
protected "$base/compose.gateway.yaml"
protected "$base/backup-frio.sh"
protected "$base/verificar-migracoes.sh"
[[ -d $gateway_state && ! -L $gateway_state ]] || fail 'Diretório de estado do gateway ausente.'
[[ $(stat -c '%u' -- "$gateway_state") == "$(id -u)" ]] || fail 'Gateway-state deve pertencer ao operador.'
gateway_mode=$(stat -c '%a' -- "$gateway_state")
(( (8#$gateway_mode & 8#022) == 0 )) || fail 'Gateway-state gravável por outros usuários.'
for command in awk cat chmod cmp cp curl cut date df dirname docker find flock grep head id mkdir mktemp mv paste realpath rm rmdir sed sha256sum sleep sort stat sync tac tail tr wc; do
    command -v "$command" > /dev/null || fail "Comando necessário ausente: $command"
done
docker compose version > /dev/null 2>&1 || fail 'Comando necessário ausente: Docker Compose'
parse_env() {
    local key=$1 value count
    count=$(grep -c "^${key}=" -- "$env_file" || true)
    (( count <= 1 )) || fail "Configuração ambígua: $key ocorre mais de uma vez no arquivo de ambiente."
    value=$(grep -E "^${key}=" "$env_file" | cut -d= -f2- || true)
    value=${value%\"}; value=${value#\"}; value=${value%\'}; value=${value#\'}
    printf '%s' "$value"
}
postgres_ref=$(parse_env POSTGRES_IMAGE)
gateway_ref=$(parse_env GATEWAY_IMAGE)
core_port=$(parse_env GATEWAY_HTTP_PORT)
public_origin=$(parse_env PUBLIC_ORIGIN)
expected_db_volume=$(parse_env HOMOLOGACAO_DB_VOLUME)
expected_files_volume=$(parse_env HOMOLOGACAO_CHECKLIST_VOLUME)
expected_frontend_network=$(parse_env HOMOLOGACAO_FRONTEND_NETWORK)
expected_backend_network=$(parse_env HOMOLOGACAO_BACKEND_NETWORK)
pwa_project_config=$(parse_env PWA_PROJECT_NAME)
[[ -z $pwa_project_config ]] || pwa_project=$pwa_project_config
[[ $core_port =~ ^[0-9]{2,5}$ ]] || fail 'GATEWAY_HTTP_PORT inválida.'
[[ $expected_db_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_DB_VOLUME inválido ou ausente.'
[[ $expected_files_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_CHECKLIST_VOLUME inválido ou ausente.'
[[ $expected_db_volume != "$expected_files_volume" ]] || fail 'Os volumes operacionais devem ser distintos.'
[[ $expected_frontend_network =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_FRONTEND_NETWORK inválida ou ausente.'
[[ $expected_backend_network =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'HOMOLOGACAO_BACKEND_NETWORK inválida ou ausente.'
[[ $expected_frontend_network != "$expected_backend_network" ]] || fail 'As redes frontend e backend devem ser distintas.'
[[ $pwa_project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail 'PWA_PROJECT_NAME inválido.'
(( 10#$core_port >= 1 && 10#$core_port <= 65535 )) || fail 'GATEWAY_HTTP_PORT fora do intervalo válido.'
[[ -z $public_origin || $public_origin =~ ^https://[^/?#@]+$ || $public_origin =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'PUBLIC_ORIGIN inválida.'
for key in PWA_ALUNO_IMAGE PWA_MOTORISTA_IMAGE PWA_SUPERVISOR_IMAGE PWA_GESTOR_IMAGE; do
    pwa_image=$(parse_env "$key") || fail "Configuração ambígua: $key."
    [[ -n $pwa_image ]] || fail "Configuração ausente: $key."
done
ledger=$state/migrations-ledger
current_file=$state/current
journal_write() {
    printf '%s\n' "$2" > "$journal/$1.new"
    chmod 600 "$journal/$1.new"
    sync -f "$journal/$1.new"
    mv -f -- "$journal/$1.new" "$journal/$1"
    sync -f "$journal"
}
journal_read() {
    [[ -f $journal/$1 ]] || fail "Journal incompleto: $1 ausente."
    cat -- "$journal/$1"
}
atomic_copy() {
    cp -- "$1" "$2.new"
    chmod 600 "$2.new"
    sync -f "$2.new"
    mv -f -- "$2.new" "$2"
    sync -f "$(dirname -- "$2")"
}
mode=normal
previous=
previous_manager=
previous_manager_ref=
manager_current_state=
db_volume=
files_volume=
postgres_id=
clone_project=
clone_db_volume=
clone_files_volume=
validation_db_volume=
validation_files_volume=
backup_dir=
baseline_version=
load_journal() {
    mode=$(journal_read mode)
    previous=$(journal_read previous-image)
    previous_manager=$(journal_read previous-manager-image)
    previous_manager_ref=$(journal_read previous-manager-ref)
    manager_current_state=$(journal_read manager-current-state)
    [[ $(journal_read candidate-manager-image) == "$manager_candidate" ]] ||
        fail 'Imagem candidata do Gestor diverge do journal.'
    db_volume=$(journal_read db-volume)
    files_volume=$(journal_read checklist-volume)
    postgres_id=$(journal_read postgres-image)
    clone_project=$(journal_read clone-project)
    clone_db_volume=$(journal_read clone-db-volume)
    clone_files_volume=$(journal_read clone-checklist-volume)
    validation_db_volume=$(journal_read validation-db-volume)
    validation_files_volume=$(journal_read validation-checklist-volume)
    backup_dir=$(journal_read backup-dir)
    baseline_version=$(cat -- "$journal/baseline-version" 2>/dev/null || true)
    [[ $mode == normal || $mode == adocao-baseline ]] || fail 'Modo de publicação inválido no journal.'
    [[ $previous =~ ^sha256:[0-9a-f]{64}$ && $postgres_id =~ ^sha256:[0-9a-f]{64}$ &&
       $previous_manager =~ ^sha256:[0-9a-f]{64}$ ]] || fail 'Imagens inválidas no journal.'
    [[ $previous_manager_ref =~ ^[A-Za-z0-9][A-Za-z0-9._/:@-]*$ ]] ||
        fail 'Referência anterior do Gestor inválida no journal.'
    [[ $manager_current_state == recorded || $manager_current_state == legacy-absent ||
       $manager_current_state == current-absent ]] || fail 'Estado do Gestor inválido no journal.'
    local volume
    for volume in "$db_volume" "$files_volume" "$clone_db_volume" "$clone_files_volume" "$validation_db_volume" "$validation_files_volume"; do
        [[ $volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ ]] || fail 'Volume inválido no journal.'
    done
}
compose_with() {
    local image=$1 dbvol=$2 filesvol=$3 proj=$4 frontend backend
    shift 4
    if [[ $proj == "$project" ]]; then
        frontend=$expected_frontend_network
        backend=$expected_backend_network
    else
        frontend=${proj}_frontend
        backend=${proj}_backend
    fi
    CORE_IMAGE=$image HOMOLOGACAO_DB_VOLUME=$dbvol HOMOLOGACAO_CHECKLIST_VOLUME=$filesvol \
        HOMOLOGACAO_FRONTEND_NETWORK=$frontend HOMOLOGACAO_BACKEND_NETWORK=$backend \
        docker compose --project-name "$proj" --env-file "$env_file" \
        -f "$base/compose.yaml" -f "$base/compose.gateway.yaml" "$@"
}
compose_active() { compose_with "$1" "$db_volume" "$files_volume" "$project" "${@:2}"; }
compose_clone() { compose_with "$1" "$clone_db_volume" "$clone_files_volume" "$clone_project" "${@:2}"; }
pwa_compose() {
    docker compose --project-name "$pwa_project" --env-file "$env_file" -f "$base/../pwa/compose.yaml" "$@"
}
pwa_compose_with_manager() {
    local manager_image=$1
    shift
    PWA_GESTOR_IMAGE=$manager_image docker compose --project-name "$pwa_project" \
        --env-file "$env_file" -f "$base/../pwa/compose.yaml" "$@"
}
manager_matches() {
    local expected=$1 require_marker=${2:-false} container gateway body health
    container=$(pwa_compose ps -q gestor | head -n 1)
    [[ -n $container ]] || return 1
    running "$container" || return 1
    [[ $(docker inspect --format '{{.Image}}' "$container" 2>/dev/null || true) == "$expected" ]] || return 1
    health=$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{end}}' "$container" 2>/dev/null || true)
    [[ $health == healthy ]] || return 1
    gateway=$(active_container gateway "$previous")
    running "$gateway" || return 1
    body=$(docker exec "$gateway" wget -qO- http://127.0.0.1:8081/canais/gestor/ 2>/dev/null) || return 1
    [[ $require_marker != true ]] || grep -Fq 'data-portal="manager"' <<< "$body"
}
validate_manager() {
    manager_matches "$1" "${2:-false}" ||
        fail "Portal do Gestor não validado para a imagem esperada: $1"
}
activate_manager() {
    local target=$1 require_marker=${2:-false} state_label=$3
    journal_write manager-transition "$state_label:$target"
    if ! manager_matches "$target" "$require_marker"; then
        pwa_compose_with_manager "$target" up -d --no-deps --wait --wait-timeout 120 gestor || return 1
    fi
    manager_matches "$target" "$require_marker" || return 1
    journal_write manager-state "$state_label-validated:$target"
}
restore_manager_previous() {
    activate_manager "$previous_manager" false previous
}
container_id() {
    local proj=$1 service=$2 image=$3 dbvol=$4 filesvol=$5
    compose_with "$image" "$dbvol" "$filesvol" "$proj" ps -aq "$service" | head -n 1
}
active_container() { container_id "$project" "$1" "${2:-$previous}" "$db_volume" "$files_volume"; }
clone_container() { container_id "$clone_project" "$1" "${2:-$candidate}" "$clone_db_volume" "$clone_files_volume"; }
running() { [[ -n ${1:-} && $(docker inspect --format '{{.State.Running}}' "$1" 2>/dev/null || true) == true ]]; }
psql_active() { compose_active "$previous" exec -T db psql -X -w -v ON_ERROR_STOP=1 -U veredas -d veredas "$@"; }
psql_clone() { compose_clone "$candidate" exec -T db psql -X -w -v ON_ERROR_STOP=1 -U veredas -d veredas "$@"; }
console_active() { local image=$1; shift; compose_active "$image" run --rm --no-deps --user www-data -T core-web php bin/console "$@" --no-interaction --no-ansi; }
console_clone() { local image=$1; shift; compose_clone "$image" run --rm --no-deps --user www-data -T core-web php bin/console "$@" --no-interaction --no-ansi; }
console_recovery() { local image=$1 dbvol=$2 filesvol=$3; shift 3; compose_with "$image" "$dbvol" "$filesvol" "$project" run --rm --no-deps --user www-data -T core-web php bin/console "$@" --no-interaction --no-ansi; }
access_code() { curl -sS --connect-timeout 5 --max-time 15 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$core_port$1" 2>/dev/null || true; }
gateway_probe() {
    local gateway expected_manager=${1:-$previous_manager} require_marker=${2:-false}
    gateway=$(active_container gateway "$previous")
    running "$gateway" || fail 'Gateway não está em execução.'
    if ! grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"' < <(docker exec "$gateway" wget -qO- http://127.0.0.1:8081/health); then fail 'Sonda interna de saúde falhou.'; fi
    docker exec "$gateway" wget -qO- http://127.0.0.1:8081/pt_BR/login > /dev/null || fail 'Sonda interna de login falhou.'
    local service path key container expected_ref expected_id actual_id
    while IFS='|' read -r service path key; do
        container=$(pwa_compose ps -q "$service" | head -n 1)
        running "$container" || fail "PWA $service não está em execução."
        expected_ref=$(parse_env "$key")
        [[ -n $expected_ref ]] || fail "Imagem esperada ausente para $service."
        expected_id=$(docker image inspect --format '{{.Id}}' "$expected_ref" 2>/dev/null || true)
        actual_id=$(docker inspect --format '{{.Image}}' "$container" 2>/dev/null || true)
        [[ -n $expected_id && $actual_id == "$expected_id" ]] || fail "Imagem ativa do PWA $service diverge da configuração."
        docker exec "$gateway" wget -qO- "http://127.0.0.1:8081/canais/$path/" > /dev/null || fail "Sonda interna do PWA $service falhou."
    done <<'PWA_SERVICES'
aluno|aluno|PWA_ALUNO_IMAGE
motorista|motorista|PWA_MOTORISTA_IMAGE
supervisor|supervisor|PWA_SUPERVISOR_IMAGE
PWA_SERVICES
    validate_manager "$expected_manager" "$require_marker"
}
core_login_probe() {
    docker exec "$1" php -r 'exit(@file_get_contents("http://127.0.0.1/pt_BR/login") === false ? 1 : 0);' || fail 'Login da aplicação não respondeu.'
}
plan_pending() { awk 'found {print} /^pending$/ {found=1}' "$1"; }
ledger_restore() {
    if [[ -f $journal/ledger.before ]]; then
        atomic_copy "$journal/ledger.before" "$ledger"
    else
        rm -f -- "$ledger"
        sync -f "$state"
    fi
}
set_result() {
    printf 'image=%s\nmanager_image=%s\ndb_volume=%s\nchecklist_volume=%s\nrelease=%s\n' "$1" "$2" "$3" "$4" "$5" > "$journal/resultado.new"
    chmod 600 "$journal/resultado.new"
    sync -f "$journal/resultado.new"
    mv -f -- "$journal/resultado.new" "$journal/resultado"
    sync -f "$journal"
}
sync_env_state() {
    local db=$1 files=$2 manager_image=$3 tmp
    [[ $db =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $files =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $db != "$files" &&
       $manager_image =~ ^sha256:[0-9a-f]{64}$ ]] ||
        fail 'Estado resultante inválido; configuração operacional não atualizada.'
    protected "$env_file"
    tmp=$(mktemp "$(dirname -- "$env_file")/.homologacao.env.XXXXXX")
    chmod 600 "$tmp"
    if ! awk -v db="$db" -v files="$files" -v manager="$manager_image" '
        BEGIN { db_seen = 0; files_seen = 0; manager_seen = 0 }
        /^HOMOLOGACAO_DB_VOLUME=/ { print "HOMOLOGACAO_DB_VOLUME=" db; db_seen++; next }
        /^HOMOLOGACAO_CHECKLIST_VOLUME=/ { print "HOMOLOGACAO_CHECKLIST_VOLUME=" files; files_seen++; next }
        /^PWA_GESTOR_IMAGE=/ { print "PWA_GESTOR_IMAGE=" manager; manager_seen++; next }
        { print }
        END { if (db_seen != 1 || files_seen != 1 || manager_seen != 1) exit 1 }
    ' "$env_file" > "$tmp"; then
        rm -f -- "$tmp"
        fail 'Configuração operacional ausente ou ambígua; liberação bloqueada.'
    fi
    sync -f "$tmp"
    mv -f -- "$tmp" "$env_file"
    chmod 600 "$env_file"
    sync -f "$(dirname -- "$env_file")"
}
cleanup_validation() {
    local container=${clone_project}-validacao-db volume
    docker rm -f "$container" > /dev/null 2>&1 || true
    for volume in "$validation_db_volume" "$validation_files_volume"; do
        if docker volume inspect "$volume" > /dev/null 2>&1; then docker volume rm "$volume" > /dev/null; fi
    done
}
cleanup_clone() {
    compose_clone "$previous" down --remove-orphans > /dev/null 2>&1 || true
    local volume network
    for volume in "$clone_db_volume" "$clone_files_volume"; do
        if docker volume inspect "$volume" > /dev/null 2>&1; then docker volume rm "$volume" > /dev/null; fi
    done
    for network in "${clone_project}_frontend" "${clone_project}_backend"; do
        docker network rm "$network" > /dev/null 2>&1 || true
    done
}
extract_backup() {
    bash "$base/backup-frio.sh" extract-to "$backup_dir" "$postgres_id" "$1" "$2" > /dev/null
    docker volume inspect "$1" > /dev/null
    docker volume inspect "$2" > /dev/null
}
validate_previous_active() {
    restore_manager_previous || fail 'Rollback do Portal do Gestor não confirmado; Gateway mantido fechado.'
    compose_active "$previous" up -d --wait --wait-timeout 120 db
    console_active "$previous" doctrine:schema:validate
    compose_active "$previous" up -d --wait --wait-timeout 150 --no-deps core-web
    gateway_probe "$previous_manager" false
}
validate_candidate_active() {
    console_active "$candidate" doctrine:schema:validate
    console_active "$candidate" doctrine:migrations:up-to-date --fail-on-unregistered
    gateway_probe "$manager_candidate" true
}
recover_without() {
    cleanup_clone
    cleanup_validation
    compose_active "$candidate" stop core-web > /dev/null 2>&1 || true
    validate_previous_active
    ledger_restore
    set_result "$previous" "$previous_manager" "$db_volume" "$files_volume" anterior
    echo 'Versão anterior validada sem restauração física.'
}
physical_recovery() {
    cleanup_clone
    cleanup_validation
    compose_active "$candidate" stop core-web db > /dev/null 2>&1 || true
    local suffix recovery_db recovery_files db_container
    suffix=$(date -u +%Y%m%d%H%M%S)-$$
    recovery_db=$project-db-recovery-${release:0:12}-$suffix
    recovery_files=$project-checklists-recovery-${release:0:12}-$suffix
    printf '%s %s\n' "$recovery_db" "$recovery_files" >> "$journal/recovery-attempts"
    chmod 600 "$journal/recovery-attempts"
    sync -f "$journal/recovery-attempts"
    journal_write recovery-db-volume "$recovery_db"
    journal_write recovery-checklist-volume "$recovery_files"
    extract_backup "$recovery_db" "$recovery_files"
    compose_with "$previous" "$recovery_db" "$recovery_files" "$project" up -d --wait --wait-timeout 120 db
    console_recovery "$previous" "$recovery_db" "$recovery_files" doctrine:schema:validate
    db_container=$(container_id "$project" db "$previous" "$recovery_db" "$recovery_files")
    if [[ $mode == adocao-baseline ]]; then
        local metadata
        metadata=$(compose_with "$previous" "$recovery_db" "$recovery_files" "$project" exec -T db psql -X -w -U veredas -d veredas -tAc "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
        [[ $metadata == f ]] || fail 'Backup de adoção já contém metadados Doctrine.'
    else
        bash "$base/verificar-migracoes.sh" check "$previous" "$db_container" "$journal/ledger.before" > "$journal/plan.recovery"
        [[ -z $(plan_pending "$journal/plan.recovery") ]] || fail 'Imagem anterior possui migrações pendentes no backup restaurado.'
    fi
    docker run --pull never --rm --network none --mount "type=volume,source=$recovery_files,destination=/files,readonly" --entrypoint sh "$postgres_id" -c 'test -d /files'
    compose_with "$previous" "$recovery_db" "$recovery_files" "$project" up -d --wait --wait-timeout 150 --no-deps core-web
    restore_manager_previous || fail 'Rollback do Portal do Gestor não confirmado; Gateway mantido fechado.'
    gateway_probe "$previous_manager" false
    ledger_restore
    set_result "$previous" "$previous_manager" "$recovery_db" "$recovery_files" anterior
    echo 'Banco e arquivos restaurados em volumes novos; volumes anteriores preservados.'
}
down_recovery() {
    compose_active "$candidate" stop core-web > /dev/null 2>&1 || return 1
    compose_active "$candidate" up -d --wait --wait-timeout 120 db || return 1
    local version hash executed
    while IFS=$'\t' read -r version hash; do
        [[ -n $version ]] || continue
        executed=$(psql_active -tAc 'SELECT version FROM public.doctrine_migration_versions ORDER BY version') || return 1
        if grep -Fxq "$version" <<< "$executed"; then
            console_active "$candidate" doctrine:migrations:execute --down "$version" || return 1
        fi
    done < <(tac "$journal/pending.tsv")
    bash "$base/verificar-migracoes.sh" check "$previous" "$(active_container db "$previous")" "$journal/ledger.before" > "$journal/plan.down" || return 1
    [[ -z $(plan_pending "$journal/plan.down") ]] || return 1
    validate_previous_active || return 1
    ledger_restore || return 1
    set_result "$previous" "$previous_manager" "$db_volume" "$files_volume" anterior || return 1
    echo 'Migrações reversíveis revertidas e versão anterior validada.'
}
all_reversible() {
    [[ $mode == normal && -f $journal/pending.tsv && -s $journal/pending.tsv ]] || return 1
    [[ -f $reversible_file ]] || return 1
    protected "$reversible_file"
    declare -A allowed=()
    local version hash extra
    while read -r version hash extra || [[ -n ${version:-} ]]; do
        [[ -z ${version:-} || $version == \#* ]] && continue
        [[ $version =~ ^DoctrineMigrations\\Version[0-9]{14}$ && $hash =~ ^[0-9a-f]{64}$ && -z ${extra:-} ]] || fail 'Lista de migrações reversíveis inválida.'
        allowed[$version]=$hash
    done < "$reversible_file"
    while IFS=$'\t' read -r version hash; do
        [[ ${allowed[$version]:-} == "$hash" ]] || return 1
    done < "$journal/pending.tsv"
}
recover_post() {
    if [[ ! -s $journal/applied.txt ]]; then
        recover_without
    elif all_reversible; then
        if ! down_recovery; then
            echo 'Rollback por down() falhou; iniciando recuperação física.' >&2
            physical_recovery
        fi
    else
        physical_recovery
    fi
}
recover_migration_failure() {
    compose_active "$candidate" stop core-web > /dev/null 2>&1 || true
    compose_active "$candidate" up -d --wait --wait-timeout 120 db
    if [[ $mode == adocao-baseline ]]; then
        local metadata
        metadata=$(psql_active -tAc "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
        if [[ $metadata == f ]]; then recover_without; return; fi
        [[ $metadata == t ]] || fail 'Estado dos metadados Doctrine não confirmado.'
        # A tabela vazia também é uma mudança de esquema e impede nova adoção.
        physical_recovery; return
    fi
    if bash "$base/verificar-migracoes.sh" check "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" > "$journal/plan.rollback-check" 2>/dev/null; then
        if cmp -s <(plan_pending "$journal/plan.rollback-check") "$journal/pending.tsv"; then
            console_active "$previous" doctrine:schema:validate
            recover_without; return
        fi
    fi
    if [[ -f $journal/plan.active ]] && bash "$base/verificar-migracoes.sh" next "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" "$journal/plan.active" > "$journal/ledger.rollback-check" 2>/dev/null; then
        recover_post; return
    fi
    physical_recovery
}
adopt_in_clone() {
    local metadata
    metadata=$(psql_clone -tAc "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
    [[ $metadata == f ]] || fail 'Adoção exige ausência de metadados Doctrine no clone.'
    console_clone "$candidate" doctrine:schema:validate
    console_clone "$candidate" doctrine:migrations:sync-metadata-storage
    console_clone "$candidate" doctrine:migrations:version "DoctrineMigrations\\$baseline_version" --add
    console_clone "$candidate" doctrine:migrations:migrate
}
adopt_active() {
    local metadata executed
    metadata=$(psql_active -tAc "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
    if [[ $metadata == t ]]; then
        executed=$(psql_active -tAc 'SELECT version FROM public.doctrine_migration_versions ORDER BY version')
        [[ $executed == "DoctrineMigrations\\$baseline_version" ]] || fail 'Metadados existentes divergem da adoção do baseline.'
        return
    fi
    console_active "$candidate" doctrine:schema:validate
    console_active "$candidate" doctrine:migrations:sync-metadata-storage
    console_active "$candidate" doctrine:migrations:version "DoctrineMigrations\\$baseline_version" --add
    console_active "$candidate" doctrine:migrations:migrate
}
case $step in
preparar)
    [[ -z ${VEREDAS_ADOPT_BASELINE:-} ]] || fail 'Adoção de baseline não integra o publicador oficial; exige procedimento e autorização próprios.'
    [[ -f $gateway_state/open && ! -L $gateway_state/open ]] || fail 'Gateway não está aberto; instalação ou recuperação manual necessária.'
    docker image inspect "$candidate" > /dev/null || fail 'Imagem candidata ausente.'
    docker image inspect "$manager_candidate" > /dev/null || fail 'Imagem candidata do Gestor ausente.'
    [[ $(docker image inspect --format '{{.Id}}' "veredas-pwa-gestor:$release" 2>/dev/null || true) == "$manager_candidate" ]] ||
        fail 'Imagem candidata do Gestor diverge da candidata validada.'
    docker run --pull never --rm --network none --entrypoint sh "$candidate" -c 'grep -Eq "all_or_nothing:[[:space:]]*true" /app/config/packages/doctrine_migrations.yaml' || fail 'Candidata sem migrações transacionais all_or_nothing.'
    migrations=$(docker run --pull never --rm --network none --entrypoint sh "$candidate" -c 'for f in /app/migrations/Version*.php; do [ -e "$f" ] && basename "$f" .php; done')
    [[ -n $migrations ]] || fail 'Candidata sem migrações Doctrine.'
    if [[ $mode == adocao-baseline ]]; then
        baseline_version=Version20261211115830
        [[ $migrations == "$baseline_version" ]] || fail 'Adoção exige somente a versão revisada do baseline.'
        baseline_hash=$(docker run --pull never --rm --network none --entrypoint sha256sum "$candidate" "/app/migrations/$baseline_version.php")
        [[ ${baseline_hash%% *} == 747287dd882d7297a0a86294c3ee9cfbbb6f18f20590d7ec4779b1a4c508412d ]] ||
            fail 'SHA-256 do baseline difere do arquivo versionado e revisado.'
        [[ ! -e $ledger ]] || fail 'Registro de migrações já existe; adoção não aplicável.'
    else
        [[ -f $ledger && ! -L $ledger && $(stat -c '%u:%a' -- "$ledger") == "$(id -u):600" ]] || fail 'Registro de migrações ausente ou desprotegido; adoção explícita necessária.'
    fi
    docker run --pull never --rm --network none --user www-data -e APP_ENV=prod -e APP_DEBUG=0 -e APP_SECRET=validacao -e 'DATABASE_URL=postgresql://veredas:validacao@127.0.0.1:5432/veredas?serverVersion=16&charset=utf8' "$candidate" php bin/console list doctrine:migrations --no-ansi > "$journal/candidate-commands.txt"
    grep -q 'doctrine:migrations:migrate' "$journal/candidate-commands.txt" || fail 'Candidata sem comando de migração.'
    available=$(df -Pk "$state" | awk 'NR == 2 {print $4}')
    [[ $available =~ ^[0-9]+$ && $available -gt 1048576 ]] || fail 'Espaço insuficiente para backup e clones.'
    gateway=$(container_id "$project" gateway "$candidate" placeholder placeholder)
    core=$(container_id "$project" core-web "$candidate" placeholder placeholder)
    db=$(container_id "$project" db "$candidate" placeholder placeholder)
    if ! running "$gateway" || ! running "$core" || ! running "$db"; then fail 'Gateway, Core e PostgreSQL ativos são pré-requisitos.'; fi
    previous=$(docker inspect --format '{{.Image}}' "$core")
    postgres_id=$(docker inspect --format '{{.Image}}' "$db")
    db_volume=$(docker inspect --format '{{range .Mounts}}{{if eq .Destination "/var/lib/postgresql/data"}}{{.Name}}{{end}}{{end}}' "$db")
    files_volume=$(docker inspect --format '{{range .Mounts}}{{if eq .Destination "/app/var/private/driver-checklists"}}{{.Name}}{{end}}{{end}}' "$core")
    [[ -n $db_volume && -n $files_volume && $db_volume != "$files_volume" ]] || fail 'Volumes ativos não identificados.'
    [[ $db_volume == "$expected_db_volume" ]] || fail 'O volume PostgreSQL montado diverge do volume operacional autorizado.'
    [[ $files_volume == "$expected_files_volume" ]] || fail 'O volume de checklists montado diverge do volume operacional autorizado.'
    docker volume inspect "$expected_db_volume" "$expected_files_volume" > /dev/null || fail 'Volumes operacionais esperados não existem.'
    if [[ -n $postgres_ref ]]; then [[ $(docker image inspect --format '{{.Id}}' "$postgres_ref") == "$postgres_id" ]] || fail 'Imagem PostgreSQL ativa diverge do manifesto.'; fi
    if [[ -n $gateway_ref ]]; then [[ $(docker image inspect --format '{{.Id}}' "$gateway_ref") == $(docker inspect --format '{{.Image}}' "$gateway") ]] || fail 'Imagem do gateway diverge do manifesto.'; fi
    previous_manager_ref=$(parse_env PWA_GESTOR_IMAGE)
    [[ $previous_manager_ref =~ ^[A-Za-z0-9][A-Za-z0-9._/:@-]*$ ]] || fail 'PWA_GESTOR_IMAGE inválida.'
    gestor=$(pwa_compose ps -q gestor | head -n 1)
    running "$gestor" || fail 'Portal do Gestor anterior não está em execução.'
    previous_manager=$(docker inspect --format '{{.Image}}' "$gestor")
    [[ $previous_manager =~ ^sha256:[0-9a-f]{64}$ ]] || fail 'Imagem anterior do Gestor inválida.'
    [[ $(docker image inspect --format '{{.Id}}' "$previous_manager_ref" 2>/dev/null || true) == "$previous_manager" ]] ||
        fail 'Imagem configurada do Gestor diverge do container ativo.'
    for container in "$core" "$db"; do
        bindings=$(docker inspect --format '{{json .HostConfig.PortBindings}}' "$container")
        [[ $bindings == '{}' || $bindings == null ]] || fail 'Core ou PostgreSQL com porta publicada; isolamento do gateway ausente.'
    done
    if ! grep -q '127.0.0.1' < <(docker inspect --format '{{json .HostConfig.PortBindings}}' "$gateway"); then fail 'Gateway deve publicar somente em loopback.'; fi
    allowed_names=" $(docker inspect --format '{{.Name}}' "$gateway" "$core" "$db" | tr -d '/' | paste -sd' ' -) "
    backend_containers=$(docker network inspect "$expected_backend_network" --format '{{range .Containers}}{{.Name}} {{end}}')
    for name in $backend_containers; do [[ $allowed_names == *" $name "* ]] || fail "Cliente desconhecido na rede do banco: $name"; done
    if [[ -f $current_file ]]; then
        protected "$current_file"
        for key in image db_volume checklist_volume; do
            [[ $(grep -c "^${key}=" "$current_file" || true) == 1 ]] ||
                fail "Registro atual ambíguo ou incompleto: $key."
        done
        [[ $(grep -E '^image=' "$current_file" | cut -d= -f2-) == "$previous" ]] || fail 'Registro atual diverge da imagem ativa.'
        [[ $(grep -E '^db_volume=' "$current_file" | cut -d= -f2-) == "$db_volume" ]] || fail 'Registro atual diverge do volume do banco.'
        [[ $(grep -E '^checklist_volume=' "$current_file" | cut -d= -f2-) == "$files_volume" ]] || fail 'Registro atual diverge do volume de checklists.'
        manager_count=$(grep -c '^manager_image=' "$current_file" || true)
        if [[ $manager_count == 1 ]]; then
            manager_current_state=recorded
            [[ $(grep -E '^manager_image=' "$current_file" | cut -d= -f2-) == "$previous_manager" ]] ||
                fail 'Registro atual diverge da imagem ativa do Gestor.'
        elif [[ $manager_count == 0 ]]; then
            # Primeira adoção do current legado: o estado anterior só é aceito
            # porque PWA_GESTOR_IMAGE e o container observado já concordam.
            manager_current_state=legacy-absent
        else
            fail 'Registro atual ambíguo para a imagem do Gestor.'
        fi
        atomic_copy "$current_file" "$journal/current.before"
    else
        [[ $mode == adocao-baseline ]] || fail 'Registro da versão atual ausente.'
        manager_current_state=current-absent
        : > "$journal/current.before.absent"
    fi
    if [[ -f $ledger ]]; then atomic_copy "$ledger" "$journal/ledger.before"; else : > "$journal/ledger.before.absent"; fi
    [[ $(access_code /health) == 200 && $(access_code /pt_BR/login) == 200 ]] || fail 'Acesso atual não está saudável antes da janela.'
    clone_project=veredas-hom-clone-${release:0:12}-$(date +%s)-$$
    clone_db_volume=${clone_project}-db
    clone_files_volume=${clone_project}-checklists
    validation_db_volume=${clone_project}-validacao-db
    validation_files_volume=${clone_project}-validacao-checklists
    backup_dir=$state/backups/$release-$(date -u +%Y%m%dT%H%M%SZ)-$$
    journal_write mode "$mode"
    journal_write release "$release"
    journal_write candidate-image "$candidate"
    journal_write candidate-manager-image "$manager_candidate"
    journal_write previous-image "$previous"
    journal_write previous-manager-image "$previous_manager"
    journal_write previous-manager-ref "$previous_manager_ref"
    journal_write manager-current-state "$manager_current_state"
    journal_write db-volume "$db_volume"
    journal_write checklist-volume "$files_volume"
    journal_write postgres-image "$postgres_id"
    journal_write clone-project "$clone_project"
    journal_write clone-db-volume "$clone_db_volume"
    journal_write clone-checklist-volume "$clone_files_volume"
    journal_write validation-db-volume "$validation_db_volume"
    journal_write validation-checklist-volume "$validation_files_volume"
    journal_write backup-dir "$backup_dir"
    [[ -z $baseline_version ]] || journal_write baseline-version "$baseline_version"
    gateway_probe "$previous_manager" false
    echo 'Candidata, versão anterior, volumes e isolamento validados.'
    ;;
bloquear)
    load_journal
    rm -f -- "$gateway_state/open"
    sync -f "$gateway_state"
    [[ $(access_code /health) == 503 ]] || fail 'Gateway não confirmou bloqueio com 503.'
    echo 'Acesso bloqueado pelo gateway.'
    ;;
parar)
    load_journal
    compose_active "$previous" stop core-web
    core=$(active_container core-web "$previous")
    ! running "$core" || fail 'Core continua em execução.'
    allowed_names=" $(docker inspect --format '{{.Name}}' "$(active_container gateway "$previous")" "$core" "$(active_container db "$previous")" | tr -d '/' | paste -sd' ' -) "
    for name in $(docker network inspect "$expected_backend_network" --format '{{range .Containers}}{{.Name}} {{end}}'); do
        [[ $allowed_names == *" $name "* ]] || fail "Cliente desconhecido na rede do banco: $name"
    done
    db=$(active_container db "$previous")
    for volume in "$db_volume" "$files_volume"; do
        for id in $(docker ps --no-trunc -q --filter "volume=$volume"); do
            [[ $id == "$db" ]] || fail "Escritor desconhecido usando o volume $volume."
        done
    done
    psql_active -tAc "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'veredas' AND pid <> pg_backend_pid();" > /dev/null
    sessions=$(psql_active -tAc "SELECT count(*) FROM pg_stat_activity WHERE datname = 'veredas' AND pid <> pg_backend_pid();")
    [[ $sessions == 0 ]] || fail 'Ainda há sessões diretas no banco.'
    compose_active "$previous" stop db
    ! running "$db" || fail 'PostgreSQL continua em execução.'
    [[ -z $(docker ps -q --filter "volume=$db_volume") && -z $(docker ps -q --filter "volume=$files_volume") ]] || fail 'Volumes ainda em uso.'
    echo 'Escritores parados e sessões do banco encerradas.'
    ;;
backup)
    load_journal
    mkdir -p -- "$state/backups"
    chmod 700 "$state/backups"
    if [[ ! -f $backup_dir/SHA256SUMS ]]; then
        mkdir -- "$backup_dir"
        chmod 700 "$backup_dir"
        bash "$base/backup-frio.sh" create "$db_volume" "$files_volume" "$backup_dir" "$postgres_id"
    fi
    for file in ledger.before current.before; do
        if [[ -f $journal/$file ]]; then atomic_copy "$journal/$file" "$backup_dir/$file"; else : > "$backup_dir/$file.absent"; chmod 600 "$backup_dir/$file.absent"; fi
    done
    (cd -- "$backup_dir" && sha256sum ledger.before* current.before* > METADATA-SHA256SUMS)
    sync -f "$backup_dir/METADATA-SHA256SUMS"
    sync -f "$backup_dir"
    echo 'Backup frio de banco, checklists e registro criado.'
    ;;
validar_backup)
    load_journal
    cleanup_validation
    extract_backup "$validation_db_volume" "$validation_files_volume"
    container=${clone_project}-validacao-db
    docker run --pull never -d --name "$container" --network none --mount "type=volume,source=$validation_db_volume,destination=/var/lib/postgresql/data" -e POSTGRES_USER=veredas -e POSTGRES_DB=veredas -e POSTGRES_PASSWORD=validacao-isolada "$postgres_id" > /dev/null
    ready=false
    for ((attempt=0; attempt<60; attempt++)); do
        if docker exec "$container" psql -X -w -U veredas -d veredas -tAc 'SELECT 1' > /dev/null 2>&1; then ready=true; break; fi
        sleep 1
    done
    [[ $ready == true ]] || fail 'PostgreSQL restaurado não iniciou.'
    tables=$(docker exec "$container" psql -X -w -U veredas -d veredas -tAc "SELECT count(*) FROM pg_tables WHERE schemaname = 'public'")
    [[ $tables -gt 0 ]] || fail 'Backup restaurado sem tabelas.'
    metadata=$(docker exec "$container" psql -X -w -U veredas -d veredas -tAc "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
    if [[ $mode == adocao-baseline ]]; then [[ $metadata == f ]] || fail 'Backup de adoção já contém metadados.'; else [[ $metadata == t ]] || fail 'Backup sem metadados de migrações.'; fi
    docker run --pull never --rm --network none --mount "type=volume,source=$validation_files_volume,destination=/files,readonly" --entrypoint sh "$postgres_id" -c 'test -d /files'
    cleanup_validation
    echo 'Restauração isolada de banco e checklists validada.'
    ;;
simular)
    load_journal
    cleanup_clone
    extract_backup "$clone_db_volume" "$clone_files_volume"
    compose_clone "$candidate" up -d --wait --wait-timeout 120 db
    console_clone "$previous" doctrine:schema:validate
    if [[ $mode == adocao-baseline ]]; then
        adopt_in_clone
        : > "$journal/pending.tsv"
        printf 'DoctrineMigrations\\%s\n' "$baseline_version" > "$journal/applied.txt"
        bash "$base/verificar-migracoes.sh" adotar "$candidate" "$(clone_container db)" "$journal/ledger.before" > "$journal/ledger.clone"
    else
        bash "$base/verificar-migracoes.sh" check "$candidate" "$(clone_container db)" "$journal/ledger.before" > "$journal/plan.clone"
        plan_pending "$journal/plan.clone" > "$journal/pending.tsv"
        cut -f1 "$journal/pending.tsv" > "$journal/applied.txt"
        console_clone "$candidate" doctrine:migrations:migrate
        bash "$base/verificar-migracoes.sh" next "$candidate" "$(clone_container db)" "$journal/ledger.before" "$journal/plan.clone" > "$journal/ledger.clone"
    fi
    chmod 600 "$journal/pending.tsv" "$journal/applied.txt" "$journal/ledger.clone"
    console_clone "$candidate" doctrine:schema:validate
    console_clone "$candidate" doctrine:migrations:up-to-date --fail-on-unregistered
    compose_clone "$candidate" up -d --wait --wait-timeout 150 --no-deps core-web
    core_login_probe "$(clone_container core-web)"
    cleanup_clone
    sync -f "$journal"
    echo 'Atualização simulada e candidata validadas em clone isolado.'
    ;;
migrar)
    load_journal
    compose_active "$candidate" up -d --wait --wait-timeout 120 db
    if [[ $mode == adocao-baseline ]]; then
        adopt_active
    else
        if [[ -f $journal/plan.active ]] && bash "$base/verificar-migracoes.sh" next "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" "$journal/plan.active" > "$journal/ledger.migrated" 2>/dev/null; then
            echo 'Migrações já aplicadas nesta transação.'
        else
            bash "$base/verificar-migracoes.sh" check "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" > "$journal/plan.active"
            cmp -s <(plan_pending "$journal/plan.active") "$journal/pending.tsv" || fail 'Pendências ativas divergem da simulação.'
            console_active "$candidate" doctrine:migrations:migrate
        fi
    fi
    console_active "$candidate" doctrine:schema:validate
    console_active "$candidate" doctrine:migrations:up-to-date --fail-on-unregistered
    echo 'Migrações aplicadas e esquema ativo validado.'
    ;;
registrar)
    load_journal
    if [[ -f $journal/ledger.new && -f $ledger ]] && cmp -s "$journal/ledger.new" "$ledger"; then echo 'Registro já atualizado.'; exit 0; fi
    if [[ $mode == adocao-baseline ]]; then
        bash "$base/verificar-migracoes.sh" adotar "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" > "$journal/ledger.new"
    else
        bash "$base/verificar-migracoes.sh" next "$candidate" "$(active_container db "$candidate")" "$journal/ledger.before" "$journal/plan.active" > "$journal/ledger.new"
    fi
    chmod 600 "$journal/ledger.new"
    sync -f "$journal/ledger.new"
    atomic_copy "$journal/ledger.new" "$ledger"
    echo 'Registro de integridade atualizado atomicamente.'
    ;;
ativar)
    load_journal
    compose_active "$candidate" up -d --wait --wait-timeout 150 --no-deps core-web
    activate_manager "$manager_candidate" true candidate ||
        fail 'Portal do Gestor candidato não foi ativado e validado; recuperação necessária.'
    gateway_probe "$manager_candidate" true
    echo 'Candidata ativada com acesso ainda bloqueado.'
    ;;
testar)
    load_journal
    validate_candidate_active
    bash "$base/verificar-migracoes.sh" check "$candidate" "$(active_container db "$candidate")" "$ledger" > "$journal/plan.test"
    [[ -z $(plan_pending "$journal/plan.test") ]] || fail 'Ainda há migrações pendentes.'
    docker image inspect "$previous" > /dev/null
    [[ $(access_code /health) == 503 ]] || fail 'Acesso não permaneceu bloqueado durante os testes.'
    set_result "$candidate" "$manager_candidate" "$db_volume" "$files_volume" "$release"
    echo 'Esquema, aplicação, imagem anterior e bloqueio validados.'
    ;;
liberar)
    load_journal
    [[ -f $journal/resultado ]] || fail 'Resultado validado ausente; liberação recusada.'
    result_image=$(grep -E '^image=' "$journal/resultado" | cut -d= -f2-)
    result_manager=$(grep -E '^manager_image=' "$journal/resultado" | cut -d= -f2-)
    result_db=$(grep -E '^db_volume=' "$journal/resultado" | cut -d= -f2-)
    result_files=$(grep -E '^checklist_volume=' "$journal/resultado" | cut -d= -f2-)
    result_release=$(grep -E '^release=' "$journal/resultado" | cut -d= -f2-)
    require_marker=false
    if [[ $result_image == "$candidate" && $result_manager == "$manager_candidate" && $result_release == "$release" ]]; then
        require_marker=true
    elif [[ $result_image == "$previous" && $result_manager == "$previous_manager" && $result_release == anterior ]]; then
        :
    else
        fail 'Resultado validado diverge do journal; liberação recusada.'
    fi
    [[ $result_db =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $result_files =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $result_db != "$result_files" ]] ||
        fail 'Volumes resultantes inválidos; liberação recusada.'
    gateway_probe "$result_manager" "$require_marker"
    if [[ -f $ledger ]]; then ledger_sha=$(sha256sum "$ledger" | awk '{print $1}'); else ledger_sha=absent; fi
    printf 'image=%s\nmanager_image=%s\ndb_volume=%s\nchecklist_volume=%s\nrelease=%s\nledger_sha256=%s\n' "$result_image" "$result_manager" "$result_db" "$result_files" "$result_release" "$ledger_sha" > "$journal/current.new"
    chmod 600 "$journal/current.new"
    sync -f "$journal/current.new"
    if [[ -f $gateway_state/open ]]; then
        cmp -s "$journal/current.new" "$current_file" || fail 'Gateway aberto com registro divergente; intervenção necessária.'
        [[ $(parse_env PWA_GESTOR_IMAGE) == "$result_manager" &&
           $(parse_env HOMOLOGACAO_DB_VOLUME) == "$result_db" &&
           $(parse_env HOMOLOGACAO_CHECKLIST_VOLUME) == "$result_files" ]] ||
            fail 'Gateway aberto com ambiente divergente; intervenção necessária.'
    else
        # Persistir volumes e Gestor efetivamente ativos antes de current/open.
        # A operação é idempotente se liberar for reexecutado após uma falha
        # entre a sincronização do ambiente, current e a abertura do Gateway.
        sync_env_state "$result_db" "$result_files" "$result_manager"
        [[ $(parse_env PWA_GESTOR_IMAGE) == "$result_manager" &&
           $(parse_env HOMOLOGACAO_DB_VOLUME) == "$result_db" &&
           $(parse_env HOMOLOGACAO_CHECKLIST_VOLUME) == "$result_files" ]] ||
            fail 'Ambiente persistente diverge do resultado validado; liberação bloqueada.'
        atomic_copy "$journal/current.new" "$current_file"
        printf 'open\n' > "$gateway_state/open.new"
        chmod 644 "$gateway_state/open.new"
        sync -f "$gateway_state/open.new"
        mv -f -- "$gateway_state/open.new" "$gateway_state/open"
        sync -f "$gateway_state"
    fi
    [[ $(access_code /health) == 200 && $(access_code /pt_BR/login) == 200 ]] || fail 'Liberação não confirmada no gateway.'
    gateway_probe "$result_manager" "$require_marker"
    if [[ -n $public_origin ]]; then
        [[ $public_origin =~ ^https://[^/?#@]+$ || $public_origin =~ ^http://127\.0\.0\.1:[0-9]+$ ]] || fail 'PUBLIC_ORIGIN inválida.'
        if ! grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"' < <(curl -fsS --connect-timeout 10 --max-time 20 "$public_origin/health"); then fail 'Saúde HTTPS não confirmada.'; fi
        [[ $(curl -fsS --connect-timeout 10 --max-time 20 -o /dev/null -w '%{http_code}' "$public_origin/pt_BR/login") == 200 ]] || fail 'Login HTTPS não confirmado.'
    fi
    echo 'Acesso liberado após validação.'
    ;;
recuperar_sem_migracao) load_journal; recover_without ;;
recuperar_migracao_falha) load_journal; recover_migration_failure ;;
recuperar_pos_migracao|recuperar_backup) load_journal; recover_post ;;
*) fail "Etapa desconhecida: $step" ;;
esac
