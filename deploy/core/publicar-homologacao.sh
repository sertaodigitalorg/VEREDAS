#!/usr/bin/env bash
set -euo pipefail

deployment_contract_version=3
script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
base=$(dirname -- "$script_path")
cd -- "$base"
umask 077

exec 8>.publicacao.lock
flock -w 300 8

deployment_script_sha256="sha256:$(sha256sum -- "$script_path" | awk '{print $1}')"
deployment_operational_sha256=$(bash ./identidade-operacional.sh digest)
if [[ ! $deployment_script_sha256 =~ ^sha256:[0-9a-f]{64}$ ||
      ! $deployment_operational_sha256 =~ ^sha256:[0-9a-f]{64}$ ]]; then
    echo 'Não foi possível identificar o publicador e seu conjunto operacional.' >&2
    exit 1
fi

# O v3 preserva os quatro campos do v2 e acrescenta a identidade determinística
# do conjunto operacional. O restante de stdin é o pacote docker save comprimido.
IFS=' ' read -r release image_id package_sha256 expected_script_sha256 expected_operational_sha256 extra
if [[ ! $release =~ ^[0-9a-f]{40}$ ||
      ! $image_id =~ ^sha256:[0-9a-f]{64}$ ||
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

package_file=$(mktemp "${TMPDIR:-/tmp}/veredas-core-package.XXXXXX")
trap 'rm -f -- "$package_file"' EXIT
cat > "$package_file"
actual_package_sha256="sha256:$(sha256sum -- "$package_file" | awk '{print $1}')"
[[ $actual_package_sha256 == "$package_sha256" ]] || {
    echo 'O checksum do pacote recebido diverge do pacote validado no CI.' >&2
    exit 1
}

candidate="veredas-core-homologacao:$release"
docker image load --quiet < "$package_file" >&2
[[ $(docker image inspect --format '{{.Id}}' "$candidate") == "$image_id" ]] || {
    echo 'A imagem carregada difere da imagem validada no CI.' >&2
    exit 1
}

secure_files=(identidade-operacional.sh operacoes-homologacao.sh orquestrar-homologacao.sh backup-frio.sh verificar-migracoes.sh compose.yaml compose.gateway.yaml gateway-homologacao.conf ../pwa/compose.yaml)
for file in "${secure_files[@]}"; do
    [[ -f $file && ! -L $file ]] || { echo "Instalação segura incompleta: $file" >&2; exit 1; }
done
[[ -d gateway-state && ! -L gateway-state ]] || { echo 'Estado do gateway ausente ou inválido.' >&2; exit 1; }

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
migration_versions_json=$(printf '%s\n' "${migration_versions[@]}" | jq -R -s 'split("\n") | map(select(length > 0))')

export CORE_IMAGE=$candidate
compose=(docker compose --project-name veredas-homologacao --env-file homologacao.env -f compose.yaml -f compose.gateway.yaml)
core_container=$("${compose[@]}" ps -q core-web)
gateway_container=$("${compose[@]}" ps -q gateway)
db_container=$("${compose[@]}" ps -q db)
for container in "$core_container" "$gateway_container" "$db_container"; do
    [[ -n $container && $(docker inspect --format '{{.State.Running}}' "$container") == true ]] || { echo 'Componente do Hub inativo após a liberação.' >&2; exit 1; }
done
[[ $(docker inspect --format '{{.Image}}' "$core_container") == "$image_id" ]] || { echo 'O Core ativo diverge da candidata.' >&2; exit 1; }

pwa_project=$(sed -n 's/^PWA_PROJECT_NAME=//p' homologacao.env | tail -n1)
[[ $pwa_project =~ ^[a-z0-9][a-z0-9_-]*$ ]] || { echo 'PWA_PROJECT_NAME inválido.' >&2; exit 1; }
pwa=(docker compose --project-name "$pwa_project" --env-file homologacao.env -f ../pwa/compose.yaml)
declare -A pwa_ids=()
for service in aluno motorista supervisor gestor; do
    container=$("${pwa[@]}" ps -q "$service")
    [[ -n $container && $(docker inspect --format '{{.State.Running}}' "$container") == true ]] || { echo "PWA $service indisponível." >&2; exit 1; }
    pwa_ids[$service]=$(docker inspect --format '{{.Image}}' "$container")
done

components_json=$(jq -cn \
    --arg core "$image_id" \
    --arg gateway "$(docker inspect --format '{{.Image}}' "$gateway_container")" \
    --arg postgres "$(docker inspect --format '{{.Image}}' "$db_container")" \
    --arg aluno "${pwa_ids[aluno]}" --arg motorista "${pwa_ids[motorista]}" \
    --arg supervisor "${pwa_ids[supervisor]}" --arg gestor "${pwa_ids[gestor]}" \
    '{core:{state:"deployed",image_id:$core},gateway:{state:"preserved",image_id:$gateway},postgres:{state:"preserved",image_id:$postgres},pwas:{aluno:{state:"preserved",image_id:$aluno},motorista:{state:"preserved",image_id:$motorista},supervisor:{state:"preserved",image_id:$supervisor},gestor:{state:"preserved",image_id:$gestor}}}')

jq -cn \
    --arg status success --arg release "$release" --arg image_id "$image_id" \
    --arg package_sha256 "$package_sha256" --argjson deployment_contract_version "$deployment_contract_version" \
    --arg deployment_script_sha256 "$deployment_script_sha256" \
    --arg deployment_operational_sha256 "$deployment_operational_sha256" \
    --arg migrations_result success --argjson migration_versions "$migration_versions_json" \
    --arg healthcheck_result success --arg login_result success --arg gateway_result success \
    --arg pwa_result preserved --arg db_volume "$db_volume" --arg checklist_volume "$checklist_volume" \
    --argjson components "$components_json" \
    '{status:$status,release:$release,image_id:$image_id,package_sha256:$package_sha256,deployment_contract_version:$deployment_contract_version,deployment_script_sha256:$deployment_script_sha256,deployment_operational_sha256:$deployment_operational_sha256,migrations_result:$migrations_result,migration_versions:$migration_versions,healthcheck_result:$healthcheck_result,login_result:$login_result,gateway_result:$gateway_result,pwa_result:$pwa_result,db_volume:$db_volume,checklist_volume:$checklist_volume,components:$components}'
