#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
CORE_DIR="$ROOT_DIR/VEREDAS-Core"
EDGE_DIR="$ROOT_DIR/VEREDAS-Edge"
PWA_DIR="$ROOT_DIR/VEREDAS-PWA"
COMMAND="${1:-up}"

case "$COMMAND" in
  up|down|restart|status|logs) ;;
  *)
    echo "Comando invalido: $COMMAND" >&2
    echo "Uso: bash scripts/wsl-stacks.sh [up|down|restart|status|logs]" >&2
    exit 1
    ;;
esac

for dir in "$CORE_DIR" "$EDGE_DIR" "$PWA_DIR"; do
  if [[ ! -f "$dir/docker-compose.yml" ]]; then
    echo "Stack nao encontrada em $dir; inicialize os submodulos antes de continuar." >&2
    exit 1
  fi
done

run_stack() {
  local name="$1"
  local dir="$2"

  echo
  echo "==> ${name}"
  cd "$dir"

  case "$COMMAND" in
    up)
      docker compose up -d --build
      ;;
    down)
      docker compose down
      ;;
    restart)
      docker compose down
      docker compose up -d --build
      ;;
    status)
      docker compose ps -a
      ;;
    logs)
      docker compose logs --tail=80
      ;;
  esac
}

if [[ "$COMMAND" == down ]]; then
  run_stack "VEREDAS PWA" "$PWA_DIR"
  run_stack "VEREDAS Edge" "$EDGE_DIR"
  run_stack "VEREDAS Core" "$CORE_DIR"
else
  run_stack "VEREDAS Core" "$CORE_DIR"
  run_stack "VEREDAS Edge" "$EDGE_DIR"
  run_stack "VEREDAS PWA" "$PWA_DIR"
fi
