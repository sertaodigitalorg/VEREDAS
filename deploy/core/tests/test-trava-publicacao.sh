#!/usr/bin/env bash
set -euo pipefail
umask 077

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
directory=$(mktemp -d)
trap 'rm -rf -- "$directory"' EXIT
install=$directory/deploy/core
mkdir -p "$install/fake-bin" "$install/gateway-state" "$directory/deploy/pwa"

for file in publicar-homologacao.sh identidade-operacional.sh; do cp "$root/deploy/core/$file" "$install/$file"; done
for file in operacoes-homologacao.sh backup-frio.sh verificar-migracoes.sh compose.yaml compose.gateway.yaml gateway-homologacao.conf; do
  printf 'fixture\n' > "$install/$file"
done
printf 'fixture\n' > "$directory/deploy/pwa/compose.yaml"
chmod 600 "$install"/*.yaml "$install"/*.conf "$directory/deploy/pwa/compose.yaml"
cat > "$install/homologacao.env" <<'ENV'
POSTGRES_IMAGE=postgres:16
GATEWAY_IMAGE=nginx:1.27-alpine
PWA_ALUNO_IMAGE=nginx:1.27-alpine
PWA_MOTORISTA_IMAGE=nginx:1.27-alpine
PWA_SUPERVISOR_IMAGE=nginx:1.27-alpine
PWA_GESTOR_IMAGE=nginx:1.27-alpine
PUBLIC_ORIGIN=https://example.invalid
GATEWAY_HTTP_PORT=18092
HOMOLOGACAO_DB_VOLUME=municipio_postgres_data
HOMOLOGACAO_CHECKLIST_VOLUME=municipio_checklist_uploads
HOMOLOGACAO_FRONTEND_NETWORK=municipio_frontend
HOMOLOGACAO_BACKEND_NETWORK=municipio_backend
PWA_PROJECT_NAME=veredas-pwa-teste
ENV
chmod 600 "$install/homologacao.env"

cat > "$install/orquestrar-homologacao.sh" <<'ORCHESTRATOR'
#!/usr/bin/env bash
set -euo pipefail
: > "$TEST_STARTED"
while [[ ! -e $TEST_RELEASE ]]; do sleep 0.05; done
exit 91
ORCHESTRATOR

cat > "$install/fake-bin/docker" <<'DOCKER'
#!/usr/bin/env bash
set -euo pipefail
if [[ ${1:-} == compose && ${2:-} == version ]]; then echo 'Docker Compose version test'
elif [[ ${1:-} == image && ${2:-} == load ]]; then cat >/dev/null
elif [[ ${1:-} == image && ${2:-} == inspect ]]; then echo "$TEST_IMAGE_ID"
else exit 1
fi
DOCKER
cat > "$install/fake-bin/jq" <<'JQ'
#!/usr/bin/env bash
set -euo pipefail
cat > /dev/null
echo '{}'
JQ
chmod 700 "$install"/*.sh "$install/fake-bin/docker" "$install/fake-bin/jq"

release=1111111111111111111111111111111111111111
image_id=sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
manager_image_id=$image_id
package=$directory/package
printf 'imagem sintetica\n' > "$package"
package_sha="sha256:$(sha256sum "$package" | awk '{print $1}')"
script_sha="sha256:$(sha256sum "$install/publicar-homologacao.sh" | awk '{print $1}')"
operational_sha=$(bash "$install/identidade-operacional.sh" digest)
export TEST_IMAGE_ID=$image_id TEST_STARTED=$directory/started TEST_RELEASE=$directory/release

{
  printf '%s %s %s %s %s %s\n' "$release" "$image_id" "$manager_image_id" "$package_sha" "$script_sha" "$operational_sha"
  cat "$package"
} | PATH="$install/fake-bin:$PATH" bash "$install/publicar-homologacao.sh" > "$directory/output" 2>&1 &
process=$!
for _ in $(seq 1 200); do
  [[ -e $TEST_STARTED ]] && break
  kill -0 "$process" 2>/dev/null || { wait "$process" || true; cat "$directory/output" >&2; exit 1; }
  sleep 0.05
done
[[ -e $TEST_STARTED ]]
if (cd "$install" && exec 8>.publicacao.lock && flock -n 8); then
  echo 'Outra publicação adquiriu a trava global durante a transação.' >&2
  exit 1
fi
: > "$TEST_RELEASE"
status=0
wait "$process" || status=$?
[[ $status == 91 ]] || { cat "$directory/output" >&2; exit 1; }
echo 'Trava global herdada e concorrência bloqueada durante a orquestração.'
