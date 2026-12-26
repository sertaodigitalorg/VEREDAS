#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
COMPOSE_FILE="$ROOT_DIR/deploy/core/compose.yaml"
BACKUP_SCRIPT="$ROOT_DIR/deploy/core/backup-frio.sh"
GUIDE_FILE="$ROOT_DIR/docs/perfil-producao-e-recuperacao.md"

fail() {
    echo "FALHA: $*" >&2
    exit 1
}

[[ -f "$COMPOSE_FILE" ]] || fail "Arquivo ausente: $COMPOSE_FILE"
[[ -f "$BACKUP_SCRIPT" ]] || fail "Arquivo ausente: $BACKUP_SCRIPT"
[[ -f "$GUIDE_FILE" ]] || fail "Arquivo ausente: $GUIDE_FILE"

# 1. Perfil enxuto: sem Ollama, pgAdmin, Redis ou MQTT obrigatorios no compose central
for forbidden in ollama pgadmin redis mqtt; do
    if grep -qiE "(^|[[:space:]])${forbidden}([[:space:]:_-]|$)" "$COMPOSE_FILE"; then
        fail "Servico/referencia nao permitida no perfil enxuto ($COMPOSE_FILE): $forbidden"
    fi
done

# 2. Exposicao segura apenas em loopback e modo prod
grep -qE '"127\.0\.0\.1:\$\{CORE_HTTP_PORT:-18090\}:80"' "$COMPOSE_FILE" ||
    fail "core-web deve escutar apenas em 127.0.0.1 no perfil enxuto."
grep -qE 'APP_ENV:[[:space:]]*prod' "$COMPOSE_FILE" ||
    fail "APP_ENV deve ser prod."
grep -qE 'APP_DEBUG:[[:space:]]*"0"' "$COMPOSE_FILE" ||
    fail "APP_DEBUG deve ser \"0\"."
grep -qE 'PUBLIC_PWA_ALLOW_LOCAL:[[:space:]]*"0"' "$COMPOSE_FILE" ||
    fail "PUBLIC_PWA_ALLOW_LOCAL deve ser \"0\"."

# 3. Imagens versionadas, segredos fora do Git e volumes nomeados
for required in 'CORE_IMAGE:?' 'POSTGRES_IMAGE:?' 'APP_SECRET:?' 'POSTGRES_PASSWORD:?' 'postgres_data:' 'checklist_uploads:' 'healthcheck:'; do
    grep -qF "$required" "$COMPOSE_FILE" ||
        fail "Contrato obrigatorio ausente em $COMPOSE_FILE: $required"
done

# 4. Script de backup frio cobre create, verify, restore e SHA256SUMS
for token in 'create)' 'verify_backup' 'SHA256SUMS' 'postgres-image.txt'; do
    grep -qF "$token" "$BACKUP_SCRIPT" ||
        fail "Contrato esperado ausente em $BACKUP_SCRIPT: $token"
done

# 5. Guia operacional cobre itens obrigatorios da issue #13
for doc_token in 'Ollama' 'pgAdmin' 'e-SUS' 'Brasil Cloud' 'SHA256SUMS' 'RPO' 'autorização específica formal' 'restauração isolada'; do
    grep -qF "$doc_token" "$GUIDE_FILE" ||
        fail "Topico obrigatorio ausente em $GUIDE_FILE: $doc_token"
done

echo "PASS: perfil de producao enxuto e contrato de recuperacao (#13) validados."
