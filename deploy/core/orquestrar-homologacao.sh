#!/usr/bin/env bash

set -euo pipefail
umask 077

base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
actions="$base/operacoes-homologacao.sh"
release=${1:-}
image=${2:-}
manager_image=${3:-}
state=${4:-}

if [[ $# != 4 || ! $release =~ ^[0-9a-f]{40}$ ||
      ! $image =~ ^sha256:[0-9a-f]{64}$ ||
      ! $manager_image =~ ^sha256:[0-9a-f]{64}$ || $state != /* ]]; then
    echo 'Uso: orquestrar-homologacao.sh REVISAO IMAGE_ID MANAGER_IMAGE_ID DIRETORIO_DE_ESTADO' >&2
    exit 2
fi
if [[ ! -d $state || -L $state || $(realpath -e -- "$state") != "$state" ||
      $(stat -c '%u:%a' -- "$state") != "$(id -u):700" ]]; then
    echo 'Diretório de estado deve ser protegido, sem symlink e com modo 0700.' >&2
    exit 1
fi
base_mode=$(stat -c '%a' -- "$base")
if [[ $(stat -c '%u' -- "$base") != "$(id -u)" ]] || (( (8#$base_mode & 8#022) != 0 )); then
    echo 'O diretório das operações deve ser protegido contra escrita por outros usuários.' >&2
    exit 1
fi
if [[ ! -f $actions || -L $actions || ! -x $actions ]]; then
    echo 'Operações de homologação ausentes ou inválidas; publicação bloqueada.' >&2
    exit 1
fi
mode=$(stat -c '%a' -- "$actions")
if [[ $(stat -c '%u' -- "$actions") != "$(id -u)" ]] || (( (8#$mode & 8#022) != 0 )); then
    echo 'Operações devem ser protegidas contra escrita por outros usuários.' >&2
    exit 1
fi

exec 9>"$state/lock"
flock -w 300 9
if [[ -e $state/active || -L $state/active ]]; then
    echo 'Transação anterior requer recuperação; publicação bloqueada.' >&2
    exit 1
fi

mkdir -- "$state/active"
sync -f "$state"
phase() {
    printf '%s\n' "$1" > "$state/active/phase.new" || return 1
    sync -f "$state/active/phase.new" || return 1
    mv -f -- "$state/active/phase.new" "$state/active/phase" || return 1
    sync -f "$state/active" || return 1
}

finish() {
    local archive_dir="$state/history" archive
    mkdir -p -- "$archive_dir" || return 1
    chmod 700 "$archive_dir" || return 1
    archive="$archive_dir/$(date -u +%Y%m%dT%H%M%SZ)-$release-$$"
    [[ ! -e $archive && ! -L $archive ]] || return 1
    mv -- "$state/active" "$archive" || return 1
    sync -f "$archive" || return 1
    sync -f "$archive_dir" || return 1
    sync -f "$state" || return 1
}

run() {
    phase "$1" || return 1
    "$actions" "$1" "$release" "$image" "$manager_image" "$state"
}

recover() {
    local method=$1
    echo 'Publicação falhou; iniciando recuperação com acesso bloqueado.' >&2
    if ! run "$method"; then
        echo 'Recuperação falhou; mantenha o bloqueio e preserve a transação.' >&2
        return 1
    fi
    if ! run liberar; then
        echo 'Falha ao liberar acesso; verifique o estado antes de qualquer restauração.' >&2
        return 1
    fi
    finish || return 1
    echo 'Versão anterior recuperada; publicação reportada como falha.' >&2
}

if ! run preparar; then
    if ! finish; then
        echo 'Preparação falhou e o journal não pôde ser arquivado; transação preservada.' >&2
    else
        echo 'Preparação falhou; nenhuma janela foi iniciada.' >&2
    fi
    exit 1
fi
if ! run bloquear; then
    echo 'Bloqueio não confirmado; transação preservada para inspeção.' >&2
    exit 1
fi

for step in parar backup validar_backup simular; do
    if ! run "$step"; then
        if ! recover recuperar_sem_migracao; then
            echo 'Intervenção necessária antes de outra publicação.' >&2
        fi
        exit 1
    fi
done
if ! run migrar; then
    if ! recover recuperar_migracao_falha; then
        echo 'Intervenção necessária antes de outra publicação.' >&2
    fi
    exit 1
fi
for step in registrar ativar testar; do
    if ! run "$step"; then
        if ! recover recuperar_pos_migracao; then
            echo 'Intervenção necessária antes de outra publicação.' >&2
        fi
        exit 1
    fi
done

if ! run liberar; then
    echo 'Liberação não confirmada; não restaure automaticamente após possível abertura.' >&2
    exit 1
fi
finish
echo 'Publicação concluída.'
