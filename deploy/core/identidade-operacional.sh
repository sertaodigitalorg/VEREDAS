#!/usr/bin/env bash
set -euo pipefail

base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

files=(
    publicar-homologacao.sh
    identidade-operacional.sh
    orquestrar-homologacao.sh
    operacoes-homologacao.sh
    backup-frio.sh
    verificar-migracoes.sh
    compose.yaml
    compose.gateway.yaml
    gateway-homologacao.conf
    ../pwa/compose.yaml
)

manifest() {
    local relative path hash
    for relative in "${files[@]}"; do
        path=$base/$relative
        [[ -f $path && ! -L $path ]] || {
            echo "Arquivo operacional ausente ou inválido: $relative" >&2
            return 1
        }
        hash=$(sha256sum -- "$path" | awk '{print $1}')
        [[ $hash =~ ^[0-9a-f]{64}$ ]] || return 1
        printf '%s  %s\n' "$hash" "$relative"
    done
}

case ${1:-digest} in
manifest)
    manifest
    ;;
digest)
    printf 'sha256:%s\n' "$(manifest | sha256sum | awk '{print $1}')"
    ;;
verify)
    [[ $# == 2 && $2 =~ ^sha256:[0-9a-f]{64}$ ]] || {
        echo 'Uso: identidade-operacional.sh verify sha256:DIGEST' >&2
        exit 2
    }
    actual=$("$0" digest)
    [[ $actual == "$2" ]] || {
        echo 'A identidade do conjunto operacional diverge da candidata.' >&2
        exit 1
    }
    ;;
*)
    echo 'Uso: identidade-operacional.sh [manifest|digest|verify sha256:DIGEST]' >&2
    exit 2
    ;;
esac
