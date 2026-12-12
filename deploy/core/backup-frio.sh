#!/usr/bin/env bash
set -euo pipefail
umask 077

fail() {
    echo "$*" >&2
    exit 1
}

protected_directory() {
    local directory=$1
    [[ -d $directory && ! -L $directory ]] || fail 'Diretório de backup inválido.'
    [[ $(stat -c '%u:%a' -- "$directory") == "$(id -u):700" ]] ||
        fail 'O diretório de backup deve pertencer ao operador e ter modo 0700.'
}

assert_stopped() {
    local volume=$1 running
    docker volume inspect "$volume" > /dev/null
    running=$(docker ps -q --filter "volume=$volume")
    [[ -z $running ]] || fail "O volume $volume ainda está em uso por um container ativo."
}

verify_backup() {
    local directory=$1
    protected_directory "$directory"
    [[ -f $directory/database.tar.gz && ! -L $directory/database.tar.gz &&
       -f $directory/checklists.tar.gz && ! -L $directory/checklists.tar.gz &&
       -f $directory/postgres-image.txt && ! -L $directory/postgres-image.txt &&
       -f $directory/SHA256SUMS && ! -L $directory/SHA256SUMS ]] ||
        fail 'Backup incompleto ou com arquivos inválidos.'
    (
        cd -- "$directory"
        sha256sum database.tar.gz checklists.tar.gz postgres-image.txt | cmp -s -- SHA256SUMS -
    ) || fail 'Os checksums do backup não conferem.'
}

archive_volume() {
    local volume=$1 image=$2 output=$3
    docker run --pull never --rm --network none \
        --mount "type=volume,source=$volume,destination=/source,readonly" \
        --entrypoint tar "$image" -C /source -czf - . > "$output"
}

extract_volume() {
    local volume=$1 image=$2 input=$3
    docker run --pull never --rm --network none \
        --mount "type=volume,source=$volume,destination=/target" \
        --entrypoint tar -i "$image" -C /target -xzf - < "$input"
}

case ${1:-} in
    create)
        [[ $# == 5 ]] || fail 'Uso: backup-frio.sh create VOLUME_DB VOLUME_CHECKLISTS DIRETORIO IMAGEM'
        database=$2
        checklists=$3
        directory=$4
        image=$5
        protected_directory "$directory"
        [[ -z $(find "$directory" -mindepth 1 -maxdepth 1 -print -quit) ]] ||
            fail 'O diretório de backup deve estar vazio.'
        [[ $database != "$checklists" ]] || fail 'Os volumes devem ser distintos.'
        assert_stopped "$database"
        assert_stopped "$checklists"
        [[ $image =~ ^sha256:[0-9a-f]{64}$ ]] || fail 'Use o ID exato da imagem PostgreSQL.'
        docker image inspect "$image" > /dev/null
        archive_volume "$database" "$image" "$directory/database.tar.gz"
        archive_volume "$checklists" "$image" "$directory/checklists.tar.gz"
        assert_stopped "$database"
        assert_stopped "$checklists"
        printf '%s\n' "$image" > "$directory/postgres-image.txt"
        sync -f "$directory/database.tar.gz"
        sync -f "$directory/checklists.tar.gz"
        sync -f "$directory/postgres-image.txt"
        (
            cd -- "$directory"
            sha256sum database.tar.gz checklists.tar.gz postgres-image.txt > SHA256SUMS
        )
        sync -f "$directory/SHA256SUMS"
        sync -f "$directory"
        verify_backup "$directory"
        echo 'Backup frio criado e checksums verificados; restauração ainda precisa ser testada.'
        ;;
    extract|extract-to)
        if [[ $1 == extract ]]; then
            [[ $# == 3 ]] || fail 'Uso: backup-frio.sh extract DIRETORIO IMAGEM'
        else
            [[ $# == 5 ]] || fail 'Uso: backup-frio.sh extract-to DIRETORIO IMAGEM VOLUME_DB VOLUME_CHECKLISTS'
            [[ $4 =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $5 =~ ^[A-Za-z0-9][A-Za-z0-9_.-]+$ && $4 != "$5" ]] || fail 'Nomes de volumes de recuperação inválidos.'
            if docker volume inspect "$4" > /dev/null 2>&1 || docker volume inspect "$5" > /dev/null 2>&1; then
                fail 'Volume de recuperação já existe; use um nome novo.'
            fi
        fi
        directory=$2
        image=$3
        verify_backup "$directory"
        [[ $image =~ ^sha256:[0-9a-f]{64}$ && $(<"$directory/postgres-image.txt") == "$image" ]] ||
            fail 'A imagem PostgreSQL difere da utilizada no backup.'
        docker image inspect "$image" > /dev/null
        database=
        checklists=
        cleanup_failed_extract() {
            local result=$? volume
            if [[ $result != 0 ]]; then
                for volume in "$database" "$checklists"; do
                    if [[ -n $volume ]] && ! docker volume rm "$volume" > /dev/null; then
                        echo "Falha ao remover volume temporário $volume." >&2
                    fi
                done
            fi
            trap - EXIT
            exit "$result"
        }
        trap cleanup_failed_extract EXIT
        if [[ $1 == extract-to ]]; then
            database=$(docker volume create --label io.veredas.backup-recovery=database "$4")
        else
            database=$(docker volume create --label io.veredas.backup-recovery=database)
        fi
        echo "Volume de recuperação do banco: $database" >&2
        if [[ $1 == extract-to ]]; then
            checklists=$(docker volume create --label io.veredas.backup-recovery=checklists "$5")
        else
            checklists=$(docker volume create --label io.veredas.backup-recovery=checklists)
        fi
        echo "Volume de recuperação dos arquivos: $checklists" >&2
        extract_volume "$database" "$image" "$directory/database.tar.gz"
        extract_volume "$checklists" "$image" "$directory/checklists.tar.gz"
        trap - EXIT
        echo 'Valide a recuperação antes de utilizar os volumes.' >&2
        printf '%s\n%s\n' "$database" "$checklists"
        ;;
    *)
        fail 'Operação desconhecida.'
        ;;
esac
