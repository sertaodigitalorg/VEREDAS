#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
umask 077
exec 9>.publicacao.lock
flock -w 300 9

# A primeira linha identifica a imagem. O restante de stdin é o docker save comprimido.
IFS=' ' read -r release image_id extra
if [[ ! $release =~ ^[0-9a-f]{40}$ || ! $image_id =~ ^sha256:[0-9a-f]{64}$ || -n $extra ]]; then
    echo 'Identificação da candidata inválida.' >&2
    exit 1
fi

candidate="veredas-core-homologacao:$release"
export CORE_IMAGE="$candidate"
compose=(docker compose --project-name veredas-homologacao --env-file homologacao.env -f compose.yaml)
"${compose[@]}" config --quiet
previous_container=$("${compose[@]}" ps -q core-web)
previous_image=
if [[ -n $previous_container ]]; then
    previous_image=$(docker inspect --format '{{.Image}}' "$previous_container")
fi

docker image load --quiet
if [[ $(docker image inspect --format '{{.Id}}' "$candidate") != "$image_id" ]]; then
    echo 'A imagem carregada difere da imagem validada no CI.' >&2
    exit 1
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
