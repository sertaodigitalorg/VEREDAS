#!/usr/bin/env bash

set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
umask 077
# O descritor 8 fica reservado para a trava global, inclusive depois do exec.
# O orquestrador usa o descritor 9 para a trava transacional do journal.
exec 8>.publicacao.lock
flock -w 300 8

# A primeira linha identifica a imagem. O restante de stdin é o docker save comprimido.
IFS=' ' read -r release image_id extra
if [[ ! $release =~ ^[0-9a-f]{40}$ || ! $image_id =~ ^sha256:[0-9a-f]{64}$ || -n $extra ]]; then
    echo 'Identificação da candidata inválida.' >&2
    exit 1
fi

candidate="veredas-core-homologacao:$release"

docker image load --quiet
if [[ $(docker image inspect --format '{{.Id}}' "$candidate") != "$image_id" ]]; then
    echo 'A imagem carregada difere da imagem validada no CI.' >&2
    exit 1
fi

# A instalação revisada do gateway ativa o controlador transacional.
# Presença parcial dos arquivos bloqueia a publicação em vez de voltar ao fluxo antigo.
secure_files=(operacoes-homologacao.sh orquestrar-homologacao.sh backup-frio.sh verificar-migracoes.sh compose.gateway.yaml gateway-homologacao.conf)
secure_present=0
for file in "${secure_files[@]}"; do
    if [[ -e $file ]]; then secure_present=$((secure_present + 1)); fi
done
if [[ -e gateway-state ]]; then secure_present=$((secure_present + 1)); fi
if (( secure_present > 0 )); then
    if (( secure_present != ${#secure_files[@]} + 1 )); then
        echo 'Instalação segura incompleta; publicação bloqueada.' >&2
        exit 1
    fi
    state="$(pwd)/publicacao-state"
    [[ ! -L $state ]] || { echo 'Diretório de estado inválido.' >&2; exit 1; }
    mkdir -p -- "$state"
    [[ ! -L $state ]] || { echo 'Diretório de estado inválido.' >&2; exit 1; }
    chmod 700 -- "$state"
    exec bash ./orquestrar-homologacao.sh "$release" "$image_id" "$state"
fi

export CORE_IMAGE="$candidate"
compose=(docker compose --project-name veredas-homologacao --env-file homologacao.env -f compose.yaml)
"${compose[@]}" config --quiet
previous_container=$("${compose[@]}" ps -q core-web)
previous_image=
if [[ -n $previous_container ]]; then
    previous_image=$(docker inspect --format '{{.Image}}' "$previous_container")
fi

"${compose[@]}" up -d --wait --wait-timeout 120 db
# A inicialização do banco vazio e a evolução de esquema são feitas pelo operador.
"${compose[@]}" run --rm --no-deps --user www-data -T core-web \
    php bin/console doctrine:schema:validate --no-interaction

public_origin=$("${compose[@]}" config --format json | jq -er '.services["core-web"].environment.DEFAULT_URI | select(test("^https://[^/?#@]+$"))')
if "${compose[@]}" up -d --wait --wait-timeout 150 --no-deps core-web &&
    curl -fsS --connect-timeout 10 --max-time 20 "$public_origin/health" | jq -e '.status == "ok"' &&
    [[ $(curl -fsS --connect-timeout 10 --max-time 20 -o /dev/null -w '%{http_code}' "$public_origin/pt_BR/login") == 200 ]]; then
    printf 'Homologação publicada. Revisão %s, imagem %s\n' "$release" "$image_id"
    exit 0
fi

echo 'A candidata falhou na ativação ou na validação HTTPS.' >&2
"${compose[@]}" ps >&2
if [[ -n $previous_image ]]; then
    docker tag "$previous_image" veredas-core-homologacao:retorno
    CORE_IMAGE=veredas-core-homologacao:retorno "${compose[@]}" up -d --wait --wait-timeout 150 --no-deps core-web
else
    "${compose[@]}" stop core-web
fi
exit 1
