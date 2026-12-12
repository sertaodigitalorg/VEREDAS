#!/usr/bin/env bash
set -euo pipefail
umask 077

# Adoção única e explícita do baseline Doctrine em esquema já existente.
# Não é chamada pelo deploy automático: um operador autorizado deve confirmar
# a revisão e o ID exato da imagem candidata somente com o baseline.
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
release=${1:-}
image_id=${2:-}
confirmation=${3:-}
if [[ $# != 3 || ! $release =~ ^[0-9a-f]{40}$ ||
      ! $image_id =~ ^sha256:[0-9a-f]{64}$ || $confirmation != ADOTAR-BASELINE ]]; then
    echo 'Uso: adotar-baseline-homologacao.sh REVISAO IMAGE_ID ADOTAR-BASELINE' >&2
    exit 2
fi
if [[ $(docker image inspect --format '{{.Id}}' "$image_id") != "$image_id" ]]; then
    echo 'Imagem candidata ausente ou divergente.' >&2
    exit 1
fi

# O descritor 8 fica reservado para a trava global, inclusive depois do exec.
# O orquestrador usa o descritor 9 para a trava transacional do journal.
exec 8>.publicacao.lock
flock -w 300 8
state="$(pwd)/publicacao-state"
[[ ! -L $state ]] || { echo 'Diretório de estado inválido.' >&2; exit 1; }
mkdir -p -- "$state"
[[ ! -L $state ]] || { echo 'Diretório de estado inválido.' >&2; exit 1; }
chmod 700 -- "$state"
VEREDAS_ADOPT_BASELINE=1 exec bash ./orquestrar-homologacao.sh "$release" "$image_id" "$state"
