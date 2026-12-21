#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
backup="$root/deploy/core/backup-frio.sh"
directory=$(mktemp -d)
image=$(docker image inspect --format '{{.Id}}' postgres:16)
database="veredas-test-db-$$-$RANDOM"
checklists="veredas-test-files-$$-$RANDOM"
recovered_db=
recovered_files=
source_container=
restored_container=

cleanup() {
    local result=$?
    for container in "$source_container" "$restored_container"; do
        if [[ -n $container ]] && ! docker rm -f "$container" > /dev/null; then
            echo 'Falha ao remover container temporário.' >&2
            result=1
        fi
    done
    for volume in "$database" "$checklists" "$recovered_db" "$recovered_files"; do
        [[ -n $volume ]] || continue
        if docker volume inspect "$volume" > /dev/null 2>&1 &&
            ! docker volume rm "$volume" > /dev/null; then
            echo 'Falha ao remover volume temporário.' >&2
            result=1
        fi
    done
    rm -f -- "$directory/database.tar.gz" "$directory/checklists.tar.gz" \
        "$directory/postgres-image.txt" "$directory/SHA256SUMS"
    rmdir -- "$directory"
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

wait_ready() {
    local container=$1 initialized=${2:-true}
    for ((attempt=0; attempt<60; attempt++)); do
        if { [[ $initialized == true ]] ||
            docker logs "$container" 2>&1 | grep -q 'PostgreSQL init process complete; ready for start up.'; } &&
            docker exec "$container" pg_isready -U postgres -d postgres > /dev/null 2>&1 &&
            docker exec "$container" psql -U postgres -d postgres -tAc 'SELECT 1' > /dev/null 2>&1; then
            return 0
        fi
        sleep 1
    done
    echo 'O PostgreSQL temporário não iniciou.' >&2
    return 1
}

docker volume create "$database" > /dev/null
docker volume create "$checklists" > /dev/null
source_container=$(docker run --pull never -d --network none \
    --mount "type=volume,source=$database,destination=/var/lib/postgresql/data" \
    -e POSTGRES_HOST_AUTH_METHOD=trust "$image")
wait_ready "$source_container" false
docker exec "$source_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
    -c "CREATE TABLE backup_probe (value text); INSERT INTO backup_probe VALUES ('before');"
docker run --pull never --rm --network none \
    --mount "type=volume,source=$checklists,destination=/files" \
    --entrypoint sh "$image" -c 'printf synthetic > /files/evidence'

if bash "$backup" create "$database" "$checklists" "$directory" "$image"; then
    echo 'O backup deveria recusar um banco ativo.' >&2
    exit 1
fi
docker stop "$source_container" > /dev/null
bash "$backup" create "$database" "$checklists" "$directory" "$image"

docker start "$source_container" > /dev/null
wait_ready "$source_container"
docker exec "$source_container" psql -U postgres -d postgres -v ON_ERROR_STOP=1 \
    -c "UPDATE backup_probe SET value = 'after';"
docker stop "$source_container" > /dev/null
docker run --pull never --rm --network none \
    --mount "type=volume,source=$checklists,destination=/files" \
    --entrypoint sh "$image" -c 'printf changed > /files/evidence'

result=$(bash "$backup" extract "$directory" "$image")
mapfile -t recovered <<< "$result"
[[ ${#recovered[@]} == 2 ]] || { echo 'Volumes de recuperação não identificados.' >&2; exit 1; }
recovered_db=${recovered[0]}
recovered_files=${recovered[1]}
restored_container=$(docker run --pull never -d --network none \
    --mount "type=volume,source=$recovered_db,destination=/var/lib/postgresql/data" \
    -e POSTGRES_HOST_AUTH_METHOD=trust "$image")
wait_ready "$restored_container"
value=$(docker exec "$restored_container" psql -U postgres -d postgres -tAc 'SELECT value FROM backup_probe')
[[ $value == before ]] || { echo 'O banco restaurado diverge do snapshot.' >&2; exit 1; }
docker run --pull never --rm --network none \
    --mount "type=volume,source=$recovered_files,destination=/files,readonly" \
    --entrypoint sh "$image" -c 'test "$(cat /files/evidence)" = synthetic'
docker run --pull never --rm --network none \
    --mount "type=volume,source=$checklists,destination=/files,readonly" \
    --entrypoint sh "$image" -c 'test "$(cat /files/evidence)" = changed'
docker start "$source_container" > /dev/null
wait_ready "$source_container"
value=$(docker exec "$source_container" psql -U postgres -d postgres -tAc 'SELECT value FROM backup_probe')
[[ $value == after ]] || { echo 'A origem não deveria ser alterada pela restauração isolada.' >&2; exit 1; }
docker stop "$source_container" > /dev/null

printf corrupt >> "$directory/database.tar.gz"
if output=$(bash "$backup" extract "$directory" "$image" 2>&1); then
    echo 'Backup corrompido deveria ser recusado.' >&2
    exit 1
fi
if [[ $output != *'Os checksums do backup não conferem.'* ]]; then
    printf 'A extração falhou por motivo inesperado:\n%s\n' "$output" >&2
    exit 1
fi
echo 'Backup frio e restauração física isolada de banco e arquivos verificados.'
