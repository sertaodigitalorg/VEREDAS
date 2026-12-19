#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
migration="$root/deploy/core/migrations/20261210-homologacao-portal-gestor.sql"
container_id=

cleanup() {
    local result=$?
    if [[ -n "$container_id" ]]; then
        if ! docker rm -f "$container_id" > /dev/null; then
            echo 'Falha ao remover o PostgreSQL temporário.' >&2
            result=1
        fi
    fi
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

container_id=$(docker run --pull never -d --rm --network none \
    --mount type=tmpfs,destination=/var/lib/postgresql/data,tmpfs-size=268435456 \
    -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16)

ready=false
for ((attempt=0; attempt<60; attempt++)); do
    if docker logs "$container_id" 2>&1 | grep -q 'PostgreSQL init process complete; ready for start up.' &&
        docker exec "$container_id" pg_isready -U postgres -d postgres > /dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 1
done
if [[ "$ready" != true ]]; then
    echo 'O PostgreSQL temporário não iniciou.' >&2
    exit 1
fi

docker exec "$container_id" createdb -U postgres conflict
for database in postgres conflict; do
    docker exec -i "$container_id" psql -w -U postgres -d "$database" -v ON_ERROR_STOP=1 <<'SQL'
CREATE TABLE operations_driver (id INT PRIMARY KEY);
CREATE TABLE operations_driver_vehicle_checklist (id INT PRIMARY KEY);
CREATE TABLE operations_supervisor_registration (id INT PRIMARY KEY);
INSERT INTO operations_driver VALUES (1);
INSERT INTO operations_driver_vehicle_checklist VALUES (1);
INSERT INTO operations_supervisor_registration VALUES (1);
SQL
done

docker exec -i "$container_id" psql -w -U postgres -d postgres -v ON_ERROR_STOP=1 < "$migration"
docker exec -i "$container_id" psql -w -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM operations_driver WHERE id = 1)
       OR NOT EXISTS (SELECT 1 FROM operations_driver_vehicle_checklist WHERE id = 1)
       OR NOT EXISTS (
           SELECT 1 FROM operations_supervisor_registration
           WHERE id = 1 AND manager_request = false AND job_title IS NULL
       )
       OR to_regclass('public.operations_driver_login_branding') IS NULL
       OR to_regclass('public.operations_driver_profile_photo') IS NULL THEN
        RAISE EXCEPTION 'A migração não preservou os dados ou não criou o esquema esperado';
    END IF;
END
$$;
SQL

docker exec "$container_id" psql -w -U postgres -d conflict -v ON_ERROR_STOP=1 \
    -c 'ALTER TABLE operations_supervisor_registration ADD job_title VARCHAR(120)'
if output=$(docker exec -i "$container_id" psql -w -U postgres -d conflict -v ON_ERROR_STOP=1 < "$migration" 2>&1); then
    echo 'A migração deveria falhar em um esquema conflitante.' >&2
    exit 1
fi
if [[ "$output" != *'column "job_title" of relation "operations_supervisor_registration" already exists'* ]]; then
    printf 'A migração falhou por motivo inesperado:\n%s\n' "$output" >&2
    exit 1
fi
docker exec -i "$container_id" psql -w -U postgres -d conflict -v ON_ERROR_STOP=1 <<'SQL'
DO $$
BEGIN
    IF to_regclass('public.operations_driver_login_branding') IS NOT NULL
       OR to_regclass('public.operations_driver_profile_photo') IS NOT NULL
       OR EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_schema = 'public'
             AND table_name = 'operations_driver_vehicle_checklist'
             AND column_name = 'departure_photo_metadata'
       ) THEN
        RAISE EXCEPTION 'A falha não reverteu a transação inteira';
    END IF;
END
$$;
SQL

echo 'Migração sintética e reversão em caso de conflito verificadas.'
