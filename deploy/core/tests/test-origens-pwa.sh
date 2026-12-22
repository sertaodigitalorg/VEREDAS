#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
compose_file="$root/deploy/core/compose.yaml"
compose_project="veredas-origin-test-${RANDOM}"

export CORE_IMAGE=veredas-core:test
export POSTGRES_IMAGE=postgres:16
export APP_SECRET=synthetic
export POSTGRES_PASSWORD=synthetic
export PUBLIC_ORIGIN=https://veredas.example.test

config=$(docker compose -p "$compose_project" -f "$compose_file" config --format json)

python3 - "$config" <<'PY'
import json
import sys

environment = json.loads(sys.argv[1])["services"]["core-web"]["environment"]
expected = "https://veredas.example.test"
for key in ("MOTORISTA_PWA_ORIGIN", "SUPERVISOR_PWA_ORIGIN", "MANAGER_PWA_ORIGIN"):
    if environment.get(key) != expected:
        raise SystemExit(f"{key} deve usar PUBLIC_ORIGIN por padrão")
print("Origens PWA públicas herdadas de PUBLIC_ORIGIN.")
PY
