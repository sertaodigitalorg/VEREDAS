#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
for command in bash flock mktemp; do
  command -v "$command" > /dev/null || { echo "Comando ausente: $command" >&2; exit 1; }
done

directory=$(mktemp -d)
release=1111111111111111111111111111111111111111
image_id=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
cleanup() {
  local result=$?
  rm -rf -- "$directory"
  trap - EXIT
  exit "$result"
}
trap cleanup EXIT

prepare_case() {
  local install="$directory/$1"
  mkdir -p "$install/fake-bin" "$install/gateway-state"
  cp "$root/deploy/core/adotar-baseline-homologacao.sh" "$install/"
  cp "$root/deploy/core/publicar-homologacao.sh" "$install/"
  cp "$root/deploy/core/orquestrar-homologacao.sh" "$install/"
  chmod 700 "$install" "$install"/*.sh "$install/fake-bin"
  chmod 755 "$install/gateway-state"
  printf 'open\n' > "$install/gateway-state/open"

  for file in backup-frio.sh verificar-migracoes.sh compose.gateway.yaml gateway-homologacao.conf; do
    printf 'fixture\n' > "$install/$file"
    chmod 600 "$install/$file"
  done

  cat > "$install/fake-bin/docker" <<'DOCKER'
#!/usr/bin/env bash
set -euo pipefail
if [[ ${1:-} == image && ${2:-} == inspect ]]; then
  printf '%s\n' "$TEST_IMAGE_ID"
elif [[ ${1:-} == image && ${2:-} == load ]]; then
  cat > /dev/null
else
  echo "docker inesperado no teste: $*" >&2
  exit 1
fi
DOCKER
  chmod 700 "$install/fake-bin/docker"

  cat > "$install/operacoes-homologacao.sh" <<'OPERATIONS'
#!/usr/bin/env bash
set -euo pipefail
if [[ $1 == preparar ]]; then
  : > "$TEST_STARTED"
  while [[ ! -e $TEST_RELEASE ]]; do sleep 0.05; done
fi
OPERATIONS
  chmod 700 "$install/operacoes-homologacao.sh"
  printf '%s\n' "$install"
}

wait_started() {
  local started=$1 process=$2
  for _ in $(seq 1 200); do
    [[ -e $started ]] && return 0
    kill -0 "$process" 2> /dev/null || { wait "$process"; return 1; }
    sleep 0.05
  done
  echo 'O entrypoint não alcançou o orquestrador.' >&2
  return 1
}

assert_old_publisher_blocked() {
  local install=$1
  if (cd "$install" && exec 9>.publicacao.lock && flock -n 9); then
    echo 'Publicador antigo adquiriu a trava durante a transação segura.' >&2
    return 1
  fi
}

run_case() {
  local entrypoint=$1 install started release_signal process
  install=$(prepare_case "$entrypoint")
  started="$install/started"
  release_signal="$install/release"
  export TEST_IMAGE_ID="$image_id" TEST_STARTED="$started" TEST_RELEASE="$release_signal"

  if [[ $entrypoint == adotar ]]; then
    PATH="$install/fake-bin:$PATH" bash "$install/adotar-baseline-homologacao.sh" \
      "$release" "$image_id" ADOTAR-BASELINE > "$install/output" 2>&1 &
  else
    ({ printf '%s %s\n' "$release" "$image_id"; printf 'imagem-sintetica\n'; } | \
      PATH="$install/fake-bin:$PATH" bash "$install/publicar-homologacao.sh") \
      > "$install/output" 2>&1 &
  fi
  process=$!
  wait_started "$started" "$process"
  assert_old_publisher_blocked "$install"
  : > "$release_signal"
  wait "$process"
}

run_case adotar
run_case publicar
echo 'Trava global preservada pelos dois entrypoints durante a orquestração.'
