#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)

PWA_HUB_IMAGE="veredas-pwa-hub:test" \
PWA_STUDENT_IMAGE="veredas-pwa-aluno:test" \
PWA_DRIVER_IMAGE="veredas-pwa-motorista:test" \
PWA_SUPERVISOR_IMAGE="veredas-pwa-supervisor:test" \
PWA_PATIENT_IMAGE="veredas-pwa-paciente:test" \
PWA_MANAGER_IMAGE="veredas-pwa-gestor:test" \
  docker compose -f "$root/deploy/pwa/compose.yaml" config --format json > /tmp/veredas-pwa-compose.json

APP_SECRET="segredo-sintetico" \
POSTGRES_PASSWORD="senha-sintetica" \
PUBLIC_ORIGIN="https://veredas.example.org" \
CORE_IMAGE="veredas-core:test" \
POSTGRES_IMAGE="postgres:16" \
PUBLIC_PWA_STUDENT_URL="https://aluno.veredas.example.org" \
PUBLIC_PWA_DRIVER_URL="https://motorista.veredas.example.org" \
PUBLIC_PWA_SUPERVISOR_URL="https://supervisor.veredas.example.org" \
PUBLIC_PWA_MANAGER_URL="https://gestor.veredas.example.org" \
  docker compose -f "$root/deploy/core/compose.yaml" config --format json > /tmp/veredas-core-compose.json

python3 - <<'PY'
import json

with open('/tmp/veredas-pwa-compose.json', encoding='utf-8') as f:
    pwa = json.load(f)

expected_services = {'pwa-hub', 'pwa-aluno', 'pwa-motorista', 'pwa-supervisor', 'pwa-paciente', 'pwa-gestor'}
actual_services = set(pwa.get('services', {}).keys())
assert actual_services == expected_services, f'Servicos inesperados: {actual_services}'

for name, svc in pwa['services'].items():
    assert svc.get('pull_policy') == 'never', f'{name} deve usar pull_policy: never'
    ports = svc.get('ports', [])
    assert len(ports) == 1 and ports[0].get('host_ip') == '127.0.0.1', f'{name} deve expor apenas 127.0.0.1'

with open('/tmp/veredas-core-compose.json', encoding='utf-8') as f:
    core = json.load(f)

env = core['services']['core-web']['environment']
assert env['PUBLIC_PWA_ALLOW_LOCAL'] == '0'
assert env['MOTORISTA_PWA_ORIGIN'] == 'https://motorista.veredas.example.org'
assert env['SUPERVISOR_PWA_ORIGIN'] == 'https://supervisor.veredas.example.org'
assert env['MANAGER_PWA_ORIGIN'] == 'https://gestor.veredas.example.org'
print('DEPLOY_PWA_AND_CORE_CORS_CONFIG_OK')
PY
rm -f /tmp/veredas-pwa-compose.json /tmp/veredas-core-compose.json
