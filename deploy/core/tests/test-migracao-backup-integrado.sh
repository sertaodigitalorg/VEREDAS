#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
app=${CORE_MIGRATIONS_TEST_APP:-"$root/VEREDAS-Core/apps/core-web"}
app=$(realpath -e -- "$app")
image=${CORE_MIGRATIONS_TEST_IMAGE:-veredas-core-ci:local}
postgres=$(docker image inspect --format '{{.Id}}' postgres:16)
directory=$(mktemp -d)
database=
files=
source_container=
restored_container=
restored_db=
restored_files=

cleanup() {
    local result=$? container volume
    for container in "$source_container" "$restored_container"; do
        if [[ -n $container ]] && ! docker rm -f "$container" > /dev/null; then
            echo 'Falha ao remover container temporário.' >&2
            result=1
        fi
    done
    for volume in "$database" "$files" "$restored_db" "$restored_files"; do
        [[ -n $volume ]] || continue
        if docker volume inspect "$volume" > /dev/null 2>&1 &&
            ! docker volume rm "$volume" > /dev/null; then
            echo 'Falha ao remover volume temporário.' >&2
            result=1
        fi
    done
    rm -f -- "$directory/database.tar.gz" "$directory/checklists.tar.gz" \
        "$directory/postgres-image.txt" "$directory/SHA256SUMS"
    rmdir -- "$directory" || result=1
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

[[ -f $app/vendor/autoload.php &&
   -f $app/tests/Fixtures/Migrations/Version20990101000000.php &&
   -f $app/tests/Fixtures/AtomicMigrations/Version20990202000000.php ]] || {
    echo 'O Core de teste deve incluir Doctrine Migrations, dependências e fixtures sintéticas.' >&2
    exit 1
}
docker image inspect "$image" > /dev/null

wait_ready() {
    local container=$1 initialized=${2:-true}
    for ((attempt=0; attempt<60; attempt++)); do
        if { [[ $initialized == true ]] ||
            docker logs "$container" 2>&1 | grep 'PostgreSQL init process complete; ready for start up.' > /dev/null; } &&
            docker exec "$container" psql -U postgres -d postgres -tAc 'SELECT 1' > /dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    echo 'O PostgreSQL temporário não iniciou.' >&2
    return 1
}

console() {
    local fixtures=$1
    shift
    docker run --pull never --rm --network "container:$source_container" --entrypoint php \
        --mount "type=bind,source=$app,destination=/app" \
        --mount "type=bind,source=$app/tests/Fixtures/$fixtures,destination=/app/migrations,readonly" \
        -e APP_ENV=prod -e APP_DEBUG=0 -e APP_SECRET=teste-sintetico \
        -e 'DATABASE_URL=postgresql://postgres@127.0.0.1:5432/postgres?serverVersion=16' \
        "$image" bin/console "$@" --no-interaction --no-ansi
}

database=$(docker volume create --label io.veredas.test=migration-backup-database)
files=$(docker volume create --label io.veredas.test=migration-backup-files)
source_container=$(docker run --pull never -d --network none \
    --mount "type=volume,source=$database,destination=/var/lib/postgresql/data" \
    -e POSTGRES_HOST_AUTH_METHOD=trust "$postgres")
wait_ready "$source_container" false
console Migrations doctrine:schema:create
console Migrations doctrine:migrations:sync-metadata-storage
docker exec "$source_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
    -c "CREATE TABLE recovery_probe (value text); INSERT INTO recovery_probe VALUES ('before');"
docker run --pull never --rm --network none \
    --mount "type=volume,source=$files,destination=/files" \
    --entrypoint sh "$postgres" -c 'printf before > /files/evidence'
docker stop "$source_container" > /dev/null
bash "$root/deploy/core/backup-frio.sh" create "$database" "$files" "$directory" "$postgres"

docker start "$source_container" > /dev/null
wait_ready "$source_container"
console Migrations doctrine:migrations:migrate
docker exec "$source_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
    -c "UPDATE recovery_probe SET value = 'after';"
docker run --pull never --rm --network none \
    --mount "type=volume,source=$files,destination=/files" \
    --entrypoint sh "$postgres" -c 'printf after > /files/evidence'

if output=$(console AtomicMigrations doctrine:migrations:migrate 2>&1); then
    echo 'A migração sintética conflitante deveria falhar.' >&2
    exit 1
fi
if [[ $output != *migration_atomic_missing_table* ]]; then
    printf 'A migração falhou por motivo inesperado:\n%s\n' "$output" >&2
    exit 1
fi
docker exec -i "$source_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
DO $$
BEGIN
    IF (SELECT value FROM recovery_probe) <> 'after'
       OR to_regclass('public.migration_test_probe') IS NULL
       OR to_regclass('public.migration_atomic_probe') IS NOT NULL
       OR (SELECT count(*) FROM doctrine_migration_versions) <> 1 THEN
        RAISE EXCEPTION 'O estado anterior à recuperação não corresponde ao teste';
    END IF;
END
$$;
SQL
docker stop "$source_container" > /dev/null

result=$(bash "$root/deploy/core/backup-frio.sh" extract "$directory" "$postgres")
mapfile -t recovered <<< "$result"
[[ ${#recovered[@]} == 2 ]] || { echo 'Volumes de recuperação não identificados.' >&2; exit 1; }
restored_db=${recovered[0]}
restored_files=${recovered[1]}
restored_container=$(docker run --pull never -d --network none \
    --mount "type=volume,source=$restored_db,destination=/var/lib/postgresql/data" \
    -e POSTGRES_HOST_AUTH_METHOD=trust "$postgres")
wait_ready "$restored_container"
docker exec -i "$restored_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
DO $$
BEGIN
    IF (SELECT value FROM recovery_probe) <> 'before'
       OR to_regclass('public.migration_test_probe') IS NOT NULL
       OR to_regclass('public.migration_atomic_probe') IS NOT NULL
       OR (SELECT count(*) FROM doctrine_migration_versions) <> 0 THEN
        RAISE EXCEPTION 'A restauração não retornou o banco ao snapshot anterior';
    END IF;
END
$$;
SQL
docker run --pull never --rm --network none \
    --mount "type=volume,source=$restored_files,destination=/files,readonly" \
    --entrypoint sh "$postgres" -c 'test "$(cat /files/evidence)" = before'
docker run --pull never --rm --network none \
    --mount "type=volume,source=$files,destination=/files,readonly" \
    --entrypoint sh "$postgres" -c 'test "$(cat /files/evidence)" = after'
docker start "$source_container" > /dev/null
wait_ready "$source_container"
value=$(docker exec "$source_container" psql -U postgres -d postgres -tAc 'SELECT value FROM recovery_probe')
[[ $value == after ]] || { echo 'A recuperação alterou o banco de origem.' >&2; exit 1; }
echo 'Doctrine e recuperação física de PostgreSQL e arquivos verificados em recursos descartáveis.'
