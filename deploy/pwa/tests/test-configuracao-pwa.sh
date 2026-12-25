#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
bash "$root/deploy/core/tests/test-origens-pwa.sh"
export HOMOLOGACAO_FRONTEND_NETWORK=veredas-test
export PWA_ALUNO_IMAGE=aluno:test PWA_MOTORISTA_IMAGE=motorista:test
export PWA_SUPERVISOR_IMAGE=supervisor:test PWA_GESTOR_IMAGE=gestor:test
config=$(docker compose -p veredas-pwa-test -f "$root/deploy/pwa/compose.yaml" config --format json)
python3 - "$config" <<'PY'
import json, sys
services = json.loads(sys.argv[1])["services"]
for name in ("aluno", "motorista", "supervisor", "gestor"):
    service = services[name]
    assert service["image"] == name + ":test", name
    assert not service.get("ports"), name
    assert "veredas-pwa-" + name in service["networks"]["frontend"]["aliases"], name
print("Imagens e rede dos quatro canais validadas.")
PY
