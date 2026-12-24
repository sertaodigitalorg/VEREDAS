#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
script="$root/deploy/core/verificar-migracoes.sh"
base=${CORE_MIGRATIONS_TEST_IMAGE:-veredas-core-ci:local}
[[ $base =~ ^[a-zA-Z0-9._:/@-]+$ ]] || { echo 'Imagem de teste inválida.' >&2; exit 1; }
docker image inspect "$base" > /dev/null
directory=$(mktemp -d)
database=
image=
changed_image=
context="$directory/context"
ledger="$directory/ledger"

cleanup() {
    local result=$? item
    if [[ -n $database ]] && ! docker rm -f "$database" > /dev/null; then
        echo 'Falha ao remover banco temporário.' >&2
        result=1
    fi
    for item in "$image" "$changed_image"; do
        [[ -n $item ]] || continue
        if ! docker image rm "$item" > /dev/null; then
            echo 'Falha ao remover imagem temporária.' >&2
            result=1
        fi
    done
    rm -f -- "$context/Dockerfile" "$context/migrations/Version20990101000000.php" \
        "$ledger" "$ledger.next" "$directory/plan"
    rmdir -- "$context/migrations" "$context" "$directory" || result=1
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

mkdir -p -- "$context/migrations"
printf 'synthetic original\n' > "$context/migrations/Version20990101000000.php"
printf 'FROM %s\nRUN rm -rf /app/migrations\nCOPY --chown=www-data:www-data migrations/ /app/migrations/\nLABEL io.veredas.test="migration-ledger-%s-%s"\n' \
    "$base" "$$" "$RANDOM" > "$context/Dockerfile"
image=$(docker build --pull=false -q "$context")

database=$(docker run --pull never --rm -d --network none \
    --mount type=tmpfs,destination=/var/lib/postgresql/data,tmpfs-size=268435456 \
    -e POSTGRES_USER=veredas -e POSTGRES_DB=veredas \
    -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16)
ready=false
for ((attempt=0; attempt<60; attempt++)); do
    if docker logs "$database" 2>&1 | grep 'PostgreSQL init process complete; ready for start up.' > /dev/null &&
        docker exec "$database" psql -U veredas -d veredas -tAc 'SELECT 1' > /dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 1
done
[[ $ready == true ]] || { echo 'PostgreSQL temporário não iniciou.' >&2; exit 1; }

expect_failure() {
    local expected=$1 output
    shift
    if output=$(bash "$script" "$@" 2>&1); then
        echo "A verificação deveria falhar: $expected" >&2
        exit 1
    fi
    [[ $output == *"$expected"* ]] || {
        printf 'Falha inesperada:\n%s\n' "$output" >&2
        exit 1
    }
}

touch "$ledger"
expect_failure 'Metadados Doctrine ausentes' check "$image" "$database" "$ledger"
docker exec "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 \
    -c 'CREATE TABLE doctrine_migration_versions (version varchar(191) PRIMARY KEY);'
bash "$script" check "$image" "$database" "$ledger" > "$directory/plan"
grep -Fxq pending "$directory/plan"
grep -Fq $'DoctrineMigrations\\Version20990101000000\t' "$directory/plan"
docker exec -i "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO doctrine_migration_versions VALUES ('DoctrineMigrations\Version20990101000000');
SQL
expect_failure 'ausente do registro de integridade' check "$image" "$database" "$ledger"
bash "$script" next "$image" "$database" "$ledger" "$directory/plan" > "$ledger.next"
mv -- "$ledger.next" "$ledger"
expect_failure 'Plano não corresponde' next "$image" "$database" "$ledger" "$directory/plan"
bash "$script" check "$image" "$database" "$ledger" > "$directory/plan"

printf 'synthetic modified\n' > "$context/migrations/Version20990101000000.php"
changed_image=$(docker build --pull=false -q "$context")
expect_failure 'ausente ou alterada' check "$changed_image" "$database" "$ledger"
expect_failure 'Migração registrada ausente ou alterada' next "$changed_image" "$database" "$ledger" "$directory/plan"
docker exec -i "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO doctrine_migration_versions VALUES ('DoctrineMigrations\Version20990103000000');
SQL
expect_failure 'desconhecida na imagem' check "$image" "$database" "$ledger"
docker exec -i "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 <<'SQL'
DELETE FROM doctrine_migration_versions WHERE version = 'DoctrineMigrations\Version20990103000000';
SQL
chmod 644 "$ledger"
expect_failure 'sem proteção 0600' check "$image" "$database" "$ledger"
chmod 600 "$ledger"
cat -- "$ledger" >> "$ledger.next"
cat -- "$ledger.next" >> "$ledger"
expect_failure 'inválido ou duplicado' check "$image" "$database" "$ledger"
mv -- "$ledger.next" "$ledger"
docker exec -i "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 <<'SQL'
DELETE FROM doctrine_migration_versions WHERE version = 'DoctrineMigrations\Version20990101000000';
SQL
expect_failure 'não consta no banco' check "$image" "$database" "$ledger"
expect_failure 'uma única migração' adotar "$image" "$database" "$directory/ledger.inexistente"
docker exec -i "$database" psql -U veredas -d veredas -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO doctrine_migration_versions VALUES ('DoctrineMigrations\Version20990101000000');
SQL
bash "$script" adotar "$image" "$database" "$directory/ledger.inexistente" > "$ledger.next"
[[ $(wc -l < "$ledger.next") == 1 ]]
grep -Eq $'^DoctrineMigrations\\\\Version20990101000000\t[0-9a-f]{64}$' "$ledger.next"
mv -- "$ledger.next" "$ledger"
chmod 600 "$ledger"
bash "$script" check "$image" "$database" "$ledger" > "$directory/plan"
[[ $(awk 'found {print} /^pending$/ {found=1}' "$directory/plan" | wc -l) == 0 ]]
echo 'Metadados ausentes, versões desconhecidas, alterações, adoção do baseline e registro de migrações verificados.'
