#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() {
    echo "$*" >&2
    exit 1
}

mode=${1:-}
image=${2:-}
database=${3:-}
ledger=${4:-}
plan=${5:-}
[[ ( ( ( $mode == check || $mode == adotar ) && $# == 4 ) || ( $mode == next && $# == 5 ) ) &&
   $image =~ ^sha256:[0-9a-f]{64}$ && $database =~ ^[0-9a-f]{64}$ ]] ||
    fail 'Uso: verificar-migracoes.sh check|adotar IMAGE_ID CONTAINER_ID REGISTRO; next exige também o plano verificado.'
if [[ $mode != adotar ]]; then
    [[ -f $ledger && ! -L $ledger && $(stat -c '%u:%a' -- "$ledger") == "$(id -u):600" ]] ||
        fail 'Registro de integridade ausente ou sem proteção 0600.'
fi
if [[ $mode == next ]]; then
    [[ -f $plan && ! -L $plan && $(stat -c '%u:%a' -- "$plan") == "$(id -u):600" ]] ||
        fail 'Plano de verificação ausente ou sem proteção 0600.'
fi
[[ $(docker image inspect --format '{{.Id}}' "$image") == "$image" ]] ||
    fail 'Imagem candidata não encontrada pelo ID informado.'
[[ $(docker inspect --format '{{.Id}}' "$database") == "$database" &&
   $(docker inspect --format '{{.State.Running}}' "$database") == true ]] ||
    fail 'Container PostgreSQL inválido ou parado.'

directory=$(mktemp -d)
cleanup() {
    local result=$?
    rm -f -- "$directory/candidate" "$directory/executed" "$directory/plan" "$directory/header"
    rmdir -- "$directory" || result=1
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

docker run --pull never --rm -i --network none --read-only --cap-drop ALL \
    --security-opt no-new-privileges --user www-data --entrypoint php "$image" -- \
    > "$directory/candidate" <<'PHP'
<?php
$directory = '/app/migrations';
if (is_link($directory) || !is_dir($directory)) {
    fwrite(STDERR, "Diretório de migrações ausente ou inválido.\n");
    exit(1);
}
foreach (new DirectoryIterator($directory) as $entry) {
    if ($entry->isDot()) {
        continue;
    }
    if ($entry->isLink() || !$entry->isFile()) {
        fwrite(STDERR, "Entrada inválida no diretório de migrações.\n");
        exit(1);
    }
    $name = $entry->getFilename();
    if (!str_ends_with($name, '.php')) {
        continue;
    }
    if (!preg_match('/^Version[0-9]{14}\.php$/D', $name)) {
        fwrite(STDERR, "Nome de migração inválido: $name\n");
        exit(1);
    }
    $hash = hash_file('sha256', $entry->getPathname());
    if ($hash === false) {
        fwrite(STDERR, "Não foi possível calcular o hash de $name.\n");
        exit(1);
    }
    echo "DoctrineMigrations\\", substr($name, 0, -4), "\t", $hash, "\n";
}
PHP
LC_ALL=C sort -o "$directory/candidate" "$directory/candidate"
metadata=$(docker exec "$database" psql -X -w -U veredas -d veredas -tAc \
    "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL")
[[ $metadata == t ]] ||
    fail 'Metadados Doctrine ausentes; baseline manual revisado é necessário.'
docker exec "$database" psql -X -w -v ON_ERROR_STOP=1 -U veredas -d veredas -tAc \
    'SELECT version FROM public.doctrine_migration_versions ORDER BY version' > "$directory/executed"

version_pattern='^DoctrineMigrations\\Version[0-9]{14}$'
hash_pattern='^[0-9a-f]{64}$'
declare -A candidate_hashes ledger_hashes executed_versions
while IFS= read -r line || [[ -n $line ]]; do
    version=${line%%$'\t'*}
    hash=${line#*$'\t'}
    [[ $version =~ $version_pattern && $hash =~ $hash_pattern &&
       $line == "$version"$'\t'"$hash" && ! ${candidate_hashes[$version]+present} ]] ||
        fail 'Manifesto de migrações da imagem inválido ou duplicado.'
    candidate_hashes[$version]=$hash
done < "$directory/candidate"
while IFS= read -r line || [[ -n $line ]]; do
    version=${line%%$'\t'*}
    hash=${line#*$'\t'}
    [[ $version =~ $version_pattern && $hash =~ $hash_pattern &&
       $line == "$version"$'\t'"$hash" && ! ${ledger_hashes[$version]+present} ]] ||
        fail 'Registro de integridade inválido ou duplicado.'
    [[ ${candidate_hashes[$version]+present} && ${candidate_hashes[$version]} == "$hash" ]] ||
        fail "Migração registrada ausente ou alterada: $version."
    ledger_hashes[$version]=$hash
done < <( [[ $mode == adotar ]] || cat -- "$ledger" )
while IFS= read -r version || [[ -n $version ]]; do
    [[ $version =~ $version_pattern && ! ${executed_versions[$version]+present} ]] ||
        fail 'Versão executada inválida ou duplicada.'
    [[ ${candidate_hashes[$version]+present} ]] ||
        fail "Versão executada desconhecida na imagem: $version."
    if [[ $mode == check && ! ${ledger_hashes[$version]+present} ]]; then
        fail "Versão executada ausente do registro de integridade: $version."
    fi
    executed_versions[$version]=1
done < "$directory/executed"
for version in "${!ledger_hashes[@]}"; do
    [[ ${executed_versions[$version]+present} ]] ||
        fail "Migração registrada não consta no banco: $version."
done
if [[ -f $ledger ]]; then
    ledger_hash=$(sha256sum "$ledger")
    ledger_hash=${ledger_hash%% *}
else
    ledger_hash=ausente
fi
candidate_hash=$(sha256sum "$directory/candidate")
candidate_hash=${candidate_hash%% *}
printf 'image %s\ndatabase %s\nledger %s\ncandidate %s\n' \
    "$image" "$database" "$ledger_hash" "$candidate_hash" > "$directory/header"
if [[ $mode == adotar ]]; then
    candidate_count=0
    executed_count=0
    for _version in "${!candidate_hashes[@]}"; do candidate_count=$((candidate_count + 1)); done
    for _version in "${!executed_versions[@]}"; do executed_count=$((executed_count + 1)); done
    [[ $candidate_count == 1 && $executed_count == 1 ]] ||
        fail 'Adoção exige uma única migração na imagem e no banco.'
    while IFS= read -r version || [[ -n $version ]]; do
        printf '%s\t%s\n' "$version" "${candidate_hashes[$version]}"
    done < "$directory/executed"
    exit 0
fi

if [[ $mode == next ]]; then
    expected_header=$(head -n 4 -- "$plan")
    cmp -s -- "$directory/header" <(printf '%s\n' "$expected_header") ||
        fail 'Plano não corresponde à imagem, banco ou registro verificados.'
    [[ $(wc -l < "$plan") -ge 4 ]] || fail 'Plano de verificação incompleto.'
    grep -Fxq 'pending' "$plan" || fail 'Plano sem seção de pendências.'
    declare -A planned_versions
    while IFS=$'\t' read -r version hash || [[ -n ${version:-} ]]; do
        [[ ${candidate_hashes[$version]+present} && $hash == "${candidate_hashes[$version]}" &&
           ! ${planned_versions[$version]+present} ]] ||
            fail 'Plano contém versões inválidas ou duplicadas.'
        planned_versions[$version]=1
    done < <(awk 'found {print} /^pending$/ {found=1}' "$plan")
    for version in "${!planned_versions[@]}"; do
        [[ ${executed_versions[$version]+present} ]] ||
            fail "Migração do plano não consta no banco após a execução: $version."
    done
    for version in "${!candidate_hashes[@]}"; do
        [[ ${executed_versions[$version]+present} ]] ||
            fail "A candidata ainda possui migrações pendentes: $version."
    done
    while IFS= read -r version || [[ -n $version ]]; do
        printf '%s\t%s\n' "$version" "${candidate_hashes[$version]}"
    done < "$directory/executed"
else
    cat -- "$directory/header"
    while IFS= read -r version || [[ -n $version ]]; do
        printf '%s\t%s\n' "$version" "${candidate_hashes[$version]}"
    done < "$directory/executed"
    printf 'pending\n'
    while IFS=$'\t' read -r version hash; do
        if [[ ! ${executed_versions[$version]+present} ]]; then
            printf '%s\t%s\n' "$version" "$hash"
        fi
    done < "$directory/candidate"
fi
