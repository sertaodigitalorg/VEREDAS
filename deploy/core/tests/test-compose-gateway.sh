#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
export CORE_IMAGE=veredas-test-core:local
export POSTGRES_IMAGE=postgres:16
export GATEWAY_IMAGE=nginx:1.27-alpine
export APP_SECRET=synthetic-secret
export POSTGRES_PASSWORD=synthetic-password
export PUBLIC_ORIGIN=https://example.invalid
export GATEWAY_HTTP_PORT=18092
export HOMOLOGACAO_FRONTEND_NETWORK=veredas-test-frontend
export HOMOLOGACAO_BACKEND_NETWORK=veredas-test-backend
export HOMOLOGACAO_DB_VOLUME=veredas-test-db
export HOMOLOGACAO_CHECKLIST_VOLUME=veredas-test-checklists

docker compose --project-name veredas-compose-test --env-file /dev/null \
    -f "$root/deploy/core/compose.yaml" -f "$root/deploy/core/compose.gateway.yaml" \
    config --format json |
    python3 -c '
import json
import sys

config = json.load(sys.stdin)
services = config["services"]
assert not services["core-web"].get("ports")
assert not services["db"].get("ports")
ports = services["gateway"]["ports"]
assert len(ports) == 1
assert ports[0]["host_ip"] == "127.0.0.1"
assert str(ports[0]["published"]) == "18092"
assert ports[0]["target"] == 80
assert set(services["gateway"]["networks"]) == {"frontend"}
assert set(services["core-web"]["networks"]) == {"frontend", "backend"}
assert set(services["db"]["networks"]) == {"backend"}
assert config["networks"]["backend"]["internal"]
assert config["networks"]["frontend"]["name"] == "veredas-test-frontend"
assert config["networks"]["backend"]["name"] == "veredas-test-backend"
assert config["volumes"]["postgres_data"]["external"]
assert config["volumes"]["postgres_data"]["name"] == "veredas-test-db"
assert config["volumes"]["checklist_uploads"]["external"]
assert config["volumes"]["checklist_uploads"]["name"] == "veredas-test-checklists"
'
echo 'Overlay: portas, redes e volumes externos verificados na configuração expandida.'
