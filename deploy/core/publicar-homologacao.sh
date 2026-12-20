#!/usr/bin/env bash
set -euo pipefail


deployment_contract_version=2
script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
cd -- "$(dirname -- "$script_path")"
umask 077
exec 9>.publicacao.lock
flock -w 300 9
deployment_script_sha256="sha256:$(sha256sum -- "$script_path" | awk '{print $1}')"
if [[ ! $deployment_script_sha256 =~ ^sha256:[0-9a-f]{64}$ ]]; then
    echo 'Não foi possível identificar o script de implantação.' >&2
    exit 1
fi

# A primeira linha identifica candidata, imagem, pacote e a versão esperada
# deste script. O restante de stdin é o docker save comprimido, cujo checksum
# é conferido antes do carregamento. Uma cópia instalada divergente falha aqui,
# antes de qualquer alteração no ambiente.
IFS=' ' read -r release image_id package_sha256 expected_deployment_script_sha256 extra
if [[ ! $release =~ ^[0-9a-f]{40}$ || ! $image_id =~ ^sha256:[0-9a-f]{64}$ || ! $package_sha256 =~ ^sha256:[0-9a-f]{64}$ || ! $expected_deployment_script_sha256 =~ ^sha256:[0-9a-f]{64}$ || -n $extra ]]; then
    echo 'Identificação da candidata inválida.' >&2
    exit 1
fi
if [[ $expected_deployment_script_sha256 != "$deployment_script_sha256" ]]; then
    echo 'O script de implantação instalado diverge da versão da candidata.' >&2
    exit 1
fi

candidate="veredas-core-homologacao:$release"
export CORE_IMAGE="$candidate"
compose=(docker compose --project-name veredas-homologacao --env-file homologacao.env -f compose.yaml)
"${compose[@]}" config --quiet >&2
previous_container=$("${compose[@]}" ps -q core-web)
previous_image=
if [[ -n $previous_container ]]; then
    previous_image=$(docker inspect --format '{{.Image}}' "$previous_container")
fi

package_file=$(mktemp "${TMPDIR:-/tmp}/veredas-core-package.XXXXXX")
trap 'rm -f -- "$package_file"' EXIT
cat > "$package_file"
actual_package_sha256="sha256:$(sha256sum -- "$package_file" | awk '{print $1}')"
if [[ $actual_package_sha256 != "$package_sha256" ]]; then
    echo 'O checksum do pacote recebido diverge do pacote validado no CI.' >&2
    exit 1
fi
docker image load --quiet < "$package_file" >&2
if [[ $(docker image inspect --format '{{.Id}}' "$candidate") != "$image_id" ]]; then
    echo 'A imagem carregada difere da imagem validada no CI.' >&2
    exit 1
fi

"${compose[@]}" up -d --wait --wait-timeout 120 db >&2
# Banco existente criado fora das migrations (por exemplo, schema:create)
# nao pode receber a baseline as cegas: exige adocao previa e comprovada.
versions_table=$("${compose[@]}" exec -T db psql -U veredas -d veredas -tAc \
    "SELECT COALESCE(to_regclass('public.doctrine_migration_versions')::text, '')")
public_table_count=$("${compose[@]}" exec -T db psql -U veredas -d veredas -tAc \
    "SELECT count(*) FROM pg_tables WHERE schemaname = 'public'")
registered_migrations=0
if [[ -n $versions_table ]]; then
    registered_migrations=$("${compose[@]}" exec -T db psql -U veredas -d veredas -tAc \
        'SELECT count(*) FROM doctrine_migration_versions')
fi
if [[ ! $public_table_count =~ ^[0-9]+$ || ! $registered_migrations =~ ^[0-9]+$ ]]; then
    echo 'Não foi possível verificar o registro de migrations do banco.' >&2
    exit 1
fi
adoption_required=false
if [[ -z $versions_table && $public_table_count -gt 0 ]]; then
    adoption_required=true
fi
if [[ -n $versions_table && $registered_migrations -eq 0 && $public_table_count -gt 1 ]]; then
    adoption_required=true
fi
if [[ $adoption_required == true ]]; then
    echo 'Banco existente sem registro de migrations: adoção da baseline necessária antes da implantação.' >&2
    exit 1
fi
# A evolução do esquema do banco de homologação faz parte do contrato: as
# migrations da imagem candidata são aplicadas antes da ativação. Com
# all_or_nothing, uma falha não deve deixar aplicação parcial das migrations.
"${compose[@]}" run --rm --no-deps --user www-data -T core-web \
    php bin/console doctrine:migrations:migrate --no-interaction >&2
migration_versions_raw=$("${compose[@]}" exec -T db psql -U veredas -d veredas -tAc \
    'SELECT version FROM doctrine_migration_versions ORDER BY version')
if [[ -z $migration_versions_raw ]]; then
    echo 'Nenhuma migration registrada após a execução das migrations.' >&2
    exit 1
fi
while IFS= read -r migration_version; do
    if [[ ! $migration_version =~ ^DoctrineMigrations\\[A-Za-z0-9_]+$ ]]; then
        echo 'Versão de migration registrada em formato inesperado.' >&2
        exit 1
    fi
done <<< "$migration_versions_raw"
migration_versions_json=$(printf '%s\n' "$migration_versions_raw" | jq -R -s 'split("\n") | map(select(length > 0))')
"${compose[@]}" run --rm --no-deps --user www-data -T core-web \
    php bin/console doctrine:schema:validate --no-interaction >&2

public_origin=$("${compose[@]}" config --format json | jq -er '.services["core-web"].environment.DEFAULT_URI | select(test("^https://[^/?#@]+$"))')
activation_ok=false
if "${compose[@]}" up -d --wait --wait-timeout 150 --no-deps core-web >&2; then
    current_container=$("${compose[@]}" ps -q core-web || true)
    current_image=
    if [[ -n $current_container ]]; then
        current_image=$(docker inspect --format '{{.Image}}' "$current_container" || true)
    fi
    if [[ $current_image == "$image_id" ]] &&
        curl -fsS --connect-timeout 10 --max-time 20 "$public_origin/health" | jq -e '.status == "ok"' >/dev/null &&
        [[ $(curl -fsS --connect-timeout 10 --max-time 20 -o /dev/null -w '%{http_code}' "$public_origin/pt_BR/login") == 200 ]]; then
        activation_ok=true
    fi
fi
if [[ $activation_ok == true ]]; then
    # stdout é reservado ao recibo estruturado consumido pelo workflow.
    jq -cn \
        --arg status success \
        --arg release "$release" \
        --arg image_id "$image_id" \
        --arg package_sha256 "$package_sha256" \
        --argjson deployment_contract_version "$deployment_contract_version" \
        --arg deployment_script_sha256 "$deployment_script_sha256" \
        --arg migrations_result success \
        --argjson migration_versions "$migration_versions_json" \
        --arg healthcheck_result success \
        --arg login_result success \
        '{status: $status, release: $release, image_id: $image_id, package_sha256: $package_sha256, deployment_contract_version: $deployment_contract_version, deployment_script_sha256: $deployment_script_sha256, migrations_result: $migrations_result, migration_versions: $migration_versions, healthcheck_result: $healthcheck_result, login_result: $login_result}'
    exit 0
fi

echo 'A candidata falhou na ativação ou na validação HTTPS.' >&2
"${compose[@]}" ps >&2
if [[ -n $previous_image ]]; then
    docker tag "$previous_image" veredas-core-homologacao:retorno >&2
    CORE_IMAGE=veredas-core-homologacao:retorno "${compose[@]}" up -d --wait --wait-timeout 150 --no-deps core-web >&2
else
    "${compose[@]}" stop core-web >&2
fi
exit 1
