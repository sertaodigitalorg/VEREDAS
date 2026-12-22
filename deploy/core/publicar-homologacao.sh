#!/usr/bin/env bash
set -euo pipefail

deployment_contract_version=4

fail() { echo "$*" >&2; exit 1; }

# Preflight: nenhuma dependência pode ser descoberta depois do fechamento do
# Gateway, do backup, das migrations ou da ativação. Em particular, a ausência
# de jq deve falhar antes de qualquer efeito operacional ou recibo.
if (( BASH_VERSINFO[0] < 4 )); then
    fail 'Dependência obrigatória incompatível: Bash 4 ou superior. Publicação não iniciada.'
fi
for command in awk cat chmod cmp cp curl cut date df dirname docker find flock grep head id jq mkdir mktemp mv paste readlink realpath rm rmdir sed sha256sum sleep sort stat sync tac tail tr wc; do
    command -v "$command" > /dev/null || fail "Dependência obrigatória ausente: $command. Publicação não iniciada."
done
printf '{}\n' | jq -e . > /dev/null || fail 'Dependência obrigatória inválida: jq. Publicação não iniciada.'

[[ ! -L ${BASH_SOURCE[0]} ]] || fail 'Publicador instalado como link simbólico; publicação bloqueada.'
script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
base=$(dirname -- "$script_path")
cd -- "$base"
umask 077

project=veredas-homologacao
env_file=homologacao.env
gateway_state=gateway-state
reversible_file=migracoes-reversiveis.txt
operations_conf=homologacao-operacoes.conf

protected_file() {
    local file=$1 mode
    [[ -f $file && ! -L $file ]] || fail "Arquivo operacional ausente ou inválido: $file"
    [[ $(stat -c '%u' -- "$file") == "$(id -u)" ]] || fail "Arquivo operacional deve pertencer ao operador: $file"
    mode=$(stat -c '%a' -- "$file")
    (( (8#$mode & 8#022) == 0 )) || fail "Arquivo operacional gravável por outros usuários: $file"
}

if [[ -e $operations_conf ]]; then
    protected_file "$operations_conf"
    declare -A seen_config=()
    while IFS='=' read -r key value || [[ -n ${key:-} ]]; do
        [[ -z ${key:-} || $key == \#* ]] && continue
        [[ $key =~ ^[A-Z_]+$ ]] || fail "Chave inválida em $operations_conf: $key"
        [[ -z ${seen_config[$key]:-} ]] || fail "Configuração ambígua: chave duplicada em $operations_conf: $key"
        seen_config[$key]=1
        case $key in
            PROJECT_NAME) project=$value ;;
            ENV_FILE) env_file=$value ;;
            GATEWAY_STATE_DIR) gateway_state=$value ;;
            REVERSIBLE_FILE) reversible_file=$value ;;
            *) fail "Chave desconhecida em $operations_conf: $key" ;;
        esac
    done < "$operations_conf"
fi
[[ $project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail 'PROJECT_NAME inválido.'
[[ -n $env_file && -n $gateway_state && -n $reversible_file ]] || fail 'Configuração operacional incompleta.'
case $gateway_state in
    gateway-state|./gateway-state|"$base/gateway-state") ;;
    *) fail 'GATEWAY_STATE_DIR deve corresponder ao diretório gateway-state montado pelo Compose.' ;;
esac
protected_file "$env_file"
[[ $(stat -c '%a' -- "$env_file") == 600 ]] || fail 'Arquivo de ambiente deve ter modo 0600.'
[[ -d $gateway_state && ! -L $gateway_state ]] || fail 'Estado do gateway ausente ou inválido.'

secure_files=(identidade-operacional.sh operacoes-homologacao.sh orquestrar-homologacao.sh backup-frio.sh verificar-migracoes.sh compose.yaml compose.gateway.yaml gateway-homologacao.conf ../pwa/compose.yaml)
for file in "${secure_files[@]}"; do
    protected_file "$file"
done

for key in GATEWAY_HTTP_PORT HOMOLOGACAO_DB_VOLUME HOMOLOGACAO_CHECKLIST_VOLUME HOMOLOGACAO_FRONTEND_NETWORK HOMOLOGACAO_BACKEND_NETWORK PWA_PROJECT_NAME PWA_ALUNO_IMAGE PWA_MOTORISTA_IMAGE PWA_SUPERVISOR_IMAGE PWA_GESTOR_IMAGE; do
    count=$(grep -c "^${key}=" -- "$env_file" || true)
    [[ $count == 1 ]] || fail "Configuração ausente ou ambígua: $key deve ocorrer exatamente uma vez no arquivo de ambiente."
done
for key in POSTGRES_IMAGE GATEWAY_IMAGE PUBLIC_ORIGIN; do
    count=$(grep -c "^${key}=" -- "$env_file" || true)
    (( count <= 1 )) || fail "Configuração ambígua: $key ocorre mais de uma vez no arquivo de ambiente."
done
pwa_project=$(sed -n 's/^PWA_PROJECT_NAME=//p' -- "$env_file")
pwa_project=${pwa_project%\"}
pwa_project=${pwa_project#\"}
pwa_project=${pwa_project%\'}
pwa_project=${pwa_project#\'}
[[ $pwa_project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || fail 'PWA_PROJECT_NAME inválido.'

exec 8>.publicacao.lock
flock -w 300 8

deployment_script_sha256="sha256:$(sha256sum -- "$script_path" | awk '{print $1}')"
deployment_operational_sha256=$(bash ./identidade-operacional.sh digest)
if [[ ! $deployment_script_sha256 =~ ^sha256:[0-9a-f]{64}$ ||
      ! $deployment_operational_sha256 =~ ^sha256:[0-9a-f]{64}$ ]]; then
    echo 'Não foi possível identificar o publicador e seu conjunto operacional.' >&2
    exit 1
fi

# O v4 acrescenta ao v3 a identidade da imagem do Portal do Gestor. O restante
# de stdin contém as imagens do Core e do Gestor em um único docker save.
IFS=' ' read -r release image_id manager_image_id package_sha256 expected_script_sha256 expected_operational_sha256 extra
if [[ ! $release =~ ^[0-9a-f]{40}$ ||
      ! $image_id =~ ^sha256:[0-9a-f]{64}$ ||
      ! $manager_image_id =~ ^sha256:[0-9a-f]{64}$ ||
      ! $package_sha256 =~ ^sha256:[0-9a-f]{64}$ ||
      ! $expected_script_sha256 =~ ^sha256:[0-9a-f]{64}$ ||
      ! $expected_operational_sha256 =~ ^sha256:[0-9a-f]{64}$ || -n $extra ]]; then
    echo 'Identificação da candidata inválida ou protocolo incompatível.' >&2
    exit 1
fi
[[ $expected_script_sha256 == "$deployment_script_sha256" ]] || {
    echo 'O publicador instalado diverge da versão da candidata.' >&2
    exit 1
}
bash ./identidade-operacional.sh verify "$expected_operational_sha256"

# A existência do binário já foi validada no preflight. Confirmar o plugin
# Compose somente após rejeitar protocolos incompatíveis, mas ainda antes de
# ler o pacote, carregar a imagem ou alterar qualquer estado operacional.
docker compose version > /dev/null 2>&1 || fail 'Dependência obrigatória ausente: Docker Compose. Publicação não iniciada.'

package_file=$(mktemp "${TMPDIR:-/tmp}/veredas-core-package.XXXXXX")
trap 'rm -f -- "$package_file"' EXIT
cat > "$package_file"
actual_package_sha256="sha256:$(sha256sum -- "$package_file" | awk '{print $1}')"
[[ $actual_package_sha256 == "$package_sha256" ]] || {
    echo 'O checksum do pacote recebido diverge do pacote validado no CI.' >&2
    exit 1
}

candidate="veredas-core-homologacao:$release"
manager_candidate="veredas-pwa-gestor:$release"
docker image load --quiet < "$package_file" >&2
[[ $(docker image inspect --format '{{.Id}}' "$candidate") == "$image_id" ]] || {
    echo 'A imagem carregada difere da imagem validada no CI.' >&2
    exit 1
}
[[ $(docker image inspect --format '{{.Id}}' "$manager_candidate") == "$manager_image_id" ]] || {
    echo 'A imagem do Portal do Gestor difere da imagem validada no CI.' >&2
    exit 1
}

# Instalação, configuração, dependências e projeto PWA já foram validados
# no preflight, antes do lock, da leitura do pacote e de qualquer efeito.

state="$base/publicacao-state"
[[ ! -L $state ]] || { echo 'Diretório de estado inválido.' >&2; exit 1; }
mkdir -p -- "$state"
chmod 700 -- "$state"

# Logs operacionais vão para stderr; stdout fica reservado ao recibo JSON único.
bash ./orquestrar-homologacao.sh "$release" "$image_id" "$state" >&2

current=$state/current
ledger=$state/migrations-ledger
[[ -f $current && ! -L $current && -f $ledger && ! -L $ledger ]] || {
    echo 'Resultado transacional ou ledger ausente após a publicação.' >&2
    exit 1
}
result_image=$(sed -n 's/^image=//p' "$current")
db_volume=$(sed -n 's/^db_volume=//p' "$current")
checklist_volume=$(sed -n 's/^checklist_volume=//p' "$current")
result_release=$(sed -n 's/^release=//p' "$current")
[[ $result_image == "$image_id" && $result_release == "$release" ]] || {
    echo 'Resultado transacional diverge da candidata.' >&2
    exit 1
}

mapfile -t migration_versions < <(cut -f1 "$ledger")
(( ${#migration_versions[@]} > 0 )) || { echo 'Ledger de migrations vazio após a publicação.' >&2; exit 1; }
for version in "${migration_versions[@]}"; do
    [[ $version =~ ^DoctrineMigrations\\Version[0-9]{14}$ ]] || { echo 'Ledger contém migration inválida.' >&2; exit 1; }
done
if ! migration_versions_json=$(printf '%s\n' "${migration_versions[@]}" | jq -R -s 'split("\n") | map(select(length > 0))'); then
    echo 'A publicação foi ativada e liberada, mas a emissão do recibo v3 falhou; nenhum recibo ou manifesto de sucesso deve ser produzido. Corrija a causa e reexecute a mesma candidata.' >&2
    exit 1
fi

export CORE_IMAGE=$candidate
compose=(docker compose --project-name "$project" --env-file "$env_file" -f compose.yaml -f compose.gateway.yaml)
core_container=$("${compose[@]}" ps -q core-web)
gateway_container=$("${compose[@]}" ps -q gateway)
db_container=$("${compose[@]}" ps -q db)
for container in "$core_container" "$gateway_container" "$db_container"; do
    [[ -n $container && $(docker inspect --format '{{.State.Running}}' "$container") == true ]] || { echo 'Componente do Hub inativo após a liberação.' >&2; exit 1; }
done
[[ $(docker inspect --format '{{.Image}}' "$core_container") == "$image_id" ]] || { echo 'O Core ativo diverge da candidata.' >&2; exit 1; }

pwa=(docker compose --project-name "$pwa_project" --env-file "$env_file" -f ../pwa/compose.yaml)
declare -A pwa_ids=()
for service in aluno motorista supervisor gestor; do
    container=$("${pwa[@]}" ps -q "$service")
    [[ -n $container && $(docker inspect --format '{{.State.Running}}' "$container") == true ]] || { echo "PWA $service indisponível." >&2; exit 1; }
    pwa_ids[$service]=$(docker inspect --format '{{.Image}}' "$container")
done
previous_manager_image=${pwa_ids[gestor]}
export PWA_GESTOR_IMAGE=$manager_candidate
if ! "${pwa[@]}" up -d --no-deps --wait --wait-timeout 120 gestor >&2; then
    PWA_GESTOR_IMAGE=$previous_manager_image "${pwa[@]}" up -d --no-deps --wait --wait-timeout 120 gestor >&2 || true
    fail 'O Portal do Gestor validado não ficou saudável; imagem anterior restaurada.'
fi
manager_container=$("${pwa[@]}" ps -q gestor)
[[ -n $manager_container && $(docker inspect --format '{{.Image}}' "$manager_container") == "$manager_image_id" ]] || {
    PWA_GESTOR_IMAGE=$previous_manager_image "${pwa[@]}" up -d --no-deps --wait --wait-timeout 120 gestor >&2 || true
    fail 'O Portal do Gestor ativo diverge da imagem validada; imagem anterior restaurada.'
}
pwa_ids[gestor]=$manager_image_id

gateway_image_id=$(docker inspect --format '{{.Image}}' "$gateway_container")
postgres_image_id=$(docker inspect --format '{{.Image}}' "$db_container")
for component_image_id in "$gateway_image_id" "$postgres_image_id" "${pwa_ids[@]}"; do
    [[ $component_image_id =~ ^sha256:[0-9a-f]{64}$ ]] || fail 'Componente preservado sem identidade válida após a publicação; nenhum recibo foi emitido.'
done
[[ $db_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $checklist_volume =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $db_volume != "$checklist_volume" ]] || fail 'Volumes resultantes inválidos após a publicação; nenhum recibo foi emitido.'

# A partir daqui a candidata já foi ativada e o Gateway liberado. Uma falha de
# serialização não deve produzir recibo parcial, manifesto de sucesso nem
# rollback destrutivo: o pipeline falha, current/ledger identificam a release
# ativa e a mesma candidata pode ser reexecutada após corrigir a causa.
if ! components_json=$(jq -cn \
    --arg core "$image_id" \
    --arg gateway "$gateway_image_id" \
    --arg postgres "$postgres_image_id" \
    --arg aluno "${pwa_ids[aluno]}" --arg motorista "${pwa_ids[motorista]}" \
    --arg supervisor "${pwa_ids[supervisor]}" --arg gestor "${pwa_ids[gestor]}" \
    '{core:{state:"deployed",image_id:$core},gateway:{state:"preserved",image_id:$gateway},postgres:{state:"preserved",image_id:$postgres},pwas:{aluno:{state:"preserved",image_id:$aluno},motorista:{state:"preserved",image_id:$motorista},supervisor:{state:"preserved",image_id:$supervisor},gestor:{state:"deployed",image_id:$gestor}}}'); then
    echo 'A publicação foi ativada e liberada, mas a emissão do recibo v3 falhou; nenhum recibo ou manifesto de sucesso deve ser produzido. Corrija a causa e reexecute a mesma candidata.' >&2
    exit 1
fi

if ! receipt_json=$(jq -cn \
    --arg status success --arg release "$release" --arg image_id "$image_id" \
    --arg manager_image_id "$manager_image_id" \
    --arg package_sha256 "$package_sha256" --argjson deployment_contract_version "$deployment_contract_version" \
    --arg deployment_script_sha256 "$deployment_script_sha256" \
    --arg deployment_operational_sha256 "$deployment_operational_sha256" \
    --arg migrations_result success --argjson migration_versions "$migration_versions_json" \
    --arg healthcheck_result success --arg login_result success --arg gateway_result success \
    --arg pwa_result manager-deployed --arg db_volume "$db_volume" --arg checklist_volume "$checklist_volume" \
    --argjson components "$components_json" \
    '{status:$status,release:$release,image_id:$image_id,manager_image_id:$manager_image_id,package_sha256:$package_sha256,deployment_contract_version:$deployment_contract_version,deployment_script_sha256:$deployment_script_sha256,deployment_operational_sha256:$deployment_operational_sha256,migrations_result:$migrations_result,migration_versions:$migration_versions,healthcheck_result:$healthcheck_result,login_result:$login_result,gateway_result:$gateway_result,pwa_result:$pwa_result,db_volume:$db_volume,checklist_volume:$checklist_volume,components:$components}'); then
    echo 'A publicação foi ativada e liberada, mas a emissão do recibo v3 falhou; nenhum recibo ou manifesto de sucesso deve ser produzido. Corrija a causa e reexecute a mesma candidata.' >&2
    exit 1
fi
printf '%s\n' "$receipt_json"
