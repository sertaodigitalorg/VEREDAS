#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
GUIDE_FILE="$ROOT_DIR/docs/implantacao-municipal-mvp1.md"
CORE_COMPOSE="$ROOT_DIR/deploy/core/compose.yaml"
GATEWAY_COMPOSE="$ROOT_DIR/deploy/core/compose.gateway.yaml"
PWA_COMPOSE="$ROOT_DIR/deploy/pwa/compose.yaml"
BACKUP_SCRIPT="$ROOT_DIR/deploy/core/backup-frio.sh"

fail() {
    echo "FALHA: $*" >&2
    exit 1
}

for required_file in "$GUIDE_FILE" "$CORE_COMPOSE" "$GATEWAY_COMPOSE" "$PWA_COMPOSE" "$BACKUP_SCRIPT"; do
    [[ -f "$required_file" ]] || fail "Arquivo obrigatorio ausente: $required_file"
done

# 1. Guia cobre requisitos obrigatorios de implantacao municipal MVP 1.0 (#28)
for token in \
    '1 instância dedicada por município' \
    'PUBLIC_PWA_ALLOW_LOCAL' \
    'PUBLIC_MANAGER_REGISTRATION_ENABLED' \
    'APP_OPERATION_TIMEZONE' \
    'deploy/core/backup-frio.sh' \
    'doctrine:migrations:migrate' \
    'doctrine:schema:validate' \
    'Rollback determinístico' \
    'Gate de Autorização para Produção'; do
    grep -qF "$token" "$GUIDE_FILE" ||
        fail "Secao/requisito obrigatorio ausente em $GUIDE_FILE: $token"
done

# 2. Executa validacao existente do perfil de producao enxuto (#13)
bash "$ROOT_DIR/deploy/core/tests/test-perfil-producao-enxuto.sh"

echo "PASS: contrato de implantacao municipal MVP 1.0 (#28) validado."
