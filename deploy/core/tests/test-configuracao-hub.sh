#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
compose="$root/deploy/core/compose.yaml"
export CORE_IMAGE=veredas-teste POSTGRES_IMAGE=postgres:16
export POSTGRES_PASSWORD=senha-sintetica APP_SECRET=segredo-sintetico
export PUBLIC_ORIGIN=https://core.example.org
export MSYS2_ENV_CONV_EXCL=PUBLIC_PWA_STUDENT_URL

check() {
    if ! grep -Fq "\"$1\": \"$2\"" <<< "$config"; then
        printf 'Configuração incorreta para %s\n' "$1" >&2
        exit 1
    fi
}

export PUBLIC_PWA_STUDENT_URL= PUBLIC_PWA_DRIVER_URL= PUBLIC_PWA_SUPERVISOR_URL= PUBLIC_PWA_MANAGER_URL=
export PUBLIC_PWA_ALLOW_LOCAL=1
config=$(docker compose -f "$compose" config --format json)
for variable in PUBLIC_PWA_STUDENT_URL PUBLIC_PWA_DRIVER_URL PUBLIC_PWA_SUPERVISOR_URL PUBLIC_PWA_MANAGER_URL; do
    check "$variable" ""
done
check PUBLIC_PWA_ALLOW_LOCAL 0

export PUBLIC_PWA_STUDENT_URL=/canais/aluno/
export PUBLIC_PWA_DRIVER_URL=https://motorista.example.org/
export PUBLIC_PWA_SUPERVISOR_URL=https://supervisor.example.org/
export PUBLIC_PWA_MANAGER_URL=https://gestor.example.org/portal/
config=$(docker compose -f "$compose" config --format json)
for variable in PUBLIC_PWA_STUDENT_URL PUBLIC_PWA_DRIVER_URL PUBLIC_PWA_SUPERVISOR_URL PUBLIC_PWA_MANAGER_URL; do
    check "$variable" "${!variable}"
done
check PUBLIC_PWA_ALLOW_LOCAL 0

echo 'Encaminhamento dos quatro destinos e bloqueio de configuração local verificados.'
