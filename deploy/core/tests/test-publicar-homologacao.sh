#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mock_bin=$tmp/bin
mkdir -p "$mock_bin"

cat > "$mock_bin/docker" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf 'docker %s\n' "$*" >> "$MOCK_LOG"
if [[ ${1:-} == image && ${2:-} == load ]]; then cat >/dev/null; exit 0; fi
if [[ ${1:-} == image && ${2:-} == inspect ]]; then
    if [[ ${MOCK_IMAGE_DIVERGES:-0} != 0 ]]; then
        echo "sha256:$(printf '0%.0s' {1..64})"
    elif [[ ${@: -1} == veredas-pwa-gestor:* ]]; then
        echo "$EXPECTED_MANAGER_IMAGE_ID"
    else
        echo "$EXPECTED_IMAGE_ID"
    fi
    exit 0
fi
if [[ ${1:-} == compose && ${2:-} == version ]]; then echo 'Docker Compose version test'; exit 0; fi
if [[ ${1:-} == compose ]]; then
    service=${@: -1}
    case $service in
        core-web) echo core-container ;;
        gateway) echo gateway-container ;;
        db) echo db-container ;;
        aluno|motorista|supervisor|gestor) echo "$service-container" ;;
    esac
    exit 0
fi
if [[ ${1:-} == inspect ]]; then
    format=${3:-}
    container=${@: -1}
    if [[ $format == *State.Running* ]]; then echo true; exit 0; fi
    case $container in
        core-container) echo "$EXPECTED_IMAGE_ID" ;;
        gateway-container) echo "sha256:$(printf '1%.0s' {1..64})" ;;
        db-container) echo "sha256:$(printf '2%.0s' {1..64})" ;;
        aluno-container) echo "sha256:$(printf '3%.0s' {1..64})" ;;
        motorista-container) echo "sha256:$(printf '4%.0s' {1..64})" ;;
        supervisor-container) echo "sha256:$(printf '5%.0s' {1..64})" ;;
        gestor-container) echo "$EXPECTED_MANAGER_IMAGE_ID" ;;
        *) exit 1 ;;
    esac
    exit 0
fi
exit 1
MOCK
chmod +x "$mock_bin/docker"

cat > "$mock_bin/jq" <<'MOCK_JQ'
#!/usr/bin/env python3
import json
import os
import sys

if "-R" in sys.argv:
    print(json.dumps([line for line in sys.stdin.read().splitlines() if line]))
    raise SystemExit(0)
if os.environ.get("MOCK_JQ_FAIL_RECEIPT") == "1" and "--arg" in sys.argv:
    raise SystemExit(1)
values = {}
json_values = {}
args = iter(sys.argv[1:])
for arg in args:
    if arg == "--arg":
        key, raw = next(args), next(args)
        values[key] = raw
    elif arg == "--argjson":
        key, raw = next(args), next(args)
        try:
            json_values[key] = json.loads(raw)
        except json.JSONDecodeError:
            raise SystemExit(f"argjson invalido para {key}: {raw!r}; argv={sys.argv!r}")
if "core" in values:
    result = {
        "core": {"state": "deployed", "image_id": values["core"]},
        "gateway": {"state": "preserved", "image_id": values["gateway"]},
        "postgres": {"state": "preserved", "image_id": values["postgres"]},
        "pwas": {name: {"state": "deployed" if name == "gestor" else "preserved", "image_id": values[name]}
                 for name in ("aluno", "motorista", "supervisor", "gestor")},
    }
else:
    result = dict(values)
    result.update(json_values)
print(json.dumps(result, separators=(",", ":")))
MOCK_JQ
chmod +x "$mock_bin/jq"

release=$(printf 'a%.0s' {1..40})
image_id="sha256:$(printf 'b%.0s' {1..64})"
manager_image_id="sha256:$(printf 'c%.0s' {1..64})"
package=$tmp/core.tar.gz
printf 'pacote sintetico v4\n' > "$package"
package_sha="sha256:$(sha256sum "$package" | awk '{print $1}')"

fail() { echo "FALHA: $*" >&2; cat "$case_dir/stderr" >&2 || true; cat "$case_dir/receipt" >&2 || true; exit 1; }

setup_case() {
    case_dir=$tmp/$1
    deploy=$case_dir/deploy/core
    mkdir -p "$deploy" "$case_dir/deploy/pwa" "$deploy/gateway-state"
    for file in publicar-homologacao.sh identidade-operacional.sh operacoes-homologacao.sh backup-frio.sh verificar-migracoes.sh compose.yaml compose.gateway.yaml gateway-homologacao.conf; do
        cp "$root/deploy/core/$file" "$deploy/$file"
    done
    cp "$root/deploy/pwa/compose.yaml" "$case_dir/deploy/pwa/compose.yaml"
    cat > "$deploy/orquestrar-homologacao.sh" <<'ORCHESTRATOR'
#!/usr/bin/env bash
set -euo pipefail
[[ ${MOCK_ORCHESTRATOR_FAIL:-0} == 0 ]] || exit 1
state=$4
mkdir -p "$state"
sed -i "s|^PWA_GESTOR_IMAGE=.*|PWA_GESTOR_IMAGE=$3|" "$(dirname -- "$0")/homologacao.env"
cat > "$state/current" <<EOF
image=$2
manager_image=$3
db_volume=municipio_postgres_data
checklist_volume=municipio_checklist_uploads
release=$1
EOF
printf 'DoctrineMigrations\\Version20261211115830\t%s\n' "$(printf '7%.0s' {1..64})" > "$state/migrations-ledger"
ORCHESTRATOR
    chmod 700 "$deploy"/*.sh
    chmod 600 "$deploy"/*.yaml "$deploy"/*.conf "$case_dir/deploy/pwa/compose.yaml"
    cat > "$deploy/homologacao.env" <<'ENV'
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
    chmod 600 "$deploy/homologacao.env"
    unset RUN_PATH
    export MOCK_LOG=$case_dir/mock.log EXPECTED_IMAGE_ID=$image_id EXPECTED_MANAGER_IMAGE_ID=$manager_image_id
    export MOCK_IMAGE_DIVERGES=0 MOCK_ORCHESTRATOR_FAIL=0 MOCK_JQ_FAIL_RECEIPT=0
    : > "$MOCK_LOG"
    script_sha="sha256:$(sha256sum "$deploy/publicar-homologacao.sh" | awk '{print $1}')"
    operational_sha=$(bash "$deploy/identidade-operacional.sh" digest)
    package_arg=$package_sha script_arg=$script_sha operational_arg=$operational_sha
    header_fields=6
}

run_case() {
    input=$case_dir/input
    if [[ $header_fields == 4 ]]; then
        printf '%s %s %s %s\n' "$release" "$image_id" "$package_arg" "$script_arg" > "$input"
    else
        printf '%s %s %s %s %s %s\n' "$release" "$image_id" "$manager_image_id" "$package_arg" "$script_arg" "$operational_arg" > "$input"
    fi
    cat "$package" >> "$input"
    set +e
    PATH="${RUN_PATH:-$mock_bin:$PATH}" bash "$deploy/publicar-homologacao.sh" < "$input" > "$case_dir/receipt" 2> "$case_dir/stderr"
    status=$?
    set -e
}

make_restricted_bin() {
    local omitted=$1 dir=$tmp/restricted-$1 cmd
    mkdir -p "$dir"
    for cmd in awk bash cat chmod cmp cp curl cut date df dirname env find flock grep head id mkdir mktemp mv paste python3 readlink realpath rm rmdir sed sha256sum sleep sort stat sync tac tail tr wc; do
        [[ $cmd == "$omitted" ]] && continue
        ln -sf "$(command -v "$cmd")" "$dir/$cmd"
    done
    cp "$mock_bin/docker" "$dir/docker"
    if [[ $omitted != jq ]]; then cp "$mock_bin/jq" "$dir/jq"; fi
    chmod +x "$dir/docker"
    [[ ! -e $dir/jq ]] || chmod +x "$dir/jq"
    printf '%s' "$dir"
}

setup_case sucesso
run_case
[[ $status == 0 ]] || fail 'publicação válida deveria concluir'
grep -Fxq "PWA_GESTOR_IMAGE=$manager_image_id" "$deploy/homologacao.env" || fail 'Gestor não foi persistido no ambiente'
grep -Fxq "manager_image=$manager_image_id" "$deploy/publicacao-state/current" || fail 'Gestor não foi consolidado em current'
if grep -Eq 'docker compose .* up ' "$MOCK_LOG"; then fail 'publicador recriou componente fora da transação'; fi
python3 - "$case_dir/receipt" "$release" "$image_id" "$manager_image_id" "$operational_sha" <<'PY' || fail 'recibo v4 inválido'
import json, sys
receipt = json.load(open(sys.argv[1], encoding="utf-8"))
assert receipt["status"] == "success" and receipt["release"] == sys.argv[2]
assert receipt["image_id"] == sys.argv[3] and receipt["manager_image_id"] == sys.argv[4]
assert receipt["image_id"] != receipt["manager_image_id"]
assert receipt["deployment_contract_version"] == 4
assert receipt["deployment_operational_sha256"] == sys.argv[5]
assert receipt["components"]["pwas"]["gestor"] == {"state": "deployed", "image_id": sys.argv[4]}
assert receipt["gateway_result"] == "success" and receipt["pwa_result"] == "manager-deployed"
assert receipt["db_volume"] == "municipio_postgres_data"
assert receipt["components"]["core"]["state"] == "deployed"
assert all(value["state"] == ("deployed" if name == "gestor" else "preserved") for name, value in receipt["components"]["pwas"].items())
PY
echo 'PASS contrato v4 e recibo estruturado'

setup_case protocolo-v3
header_fields=4
run_case
[[ $status != 0 && ! -s $MOCK_LOG && ! -s $case_dir/receipt ]] || fail 'protocolo v3 deveria falhar antes do Docker'
echo 'PASS protocolo incompatível falha fechado'

setup_case checksum
package_arg="sha256:$(printf '0%.0s' {1..64})"
run_case
[[ $status != 0 && ! -s $case_dir/receipt ]] || fail 'checksum divergente deveria bloquear sem recibo'
[[ $(cat "$MOCK_LOG") == 'docker compose version' ]] || fail 'checksum divergente deveria bloquear antes do load'
echo 'PASS checksum divergente'

setup_case script
script_arg="sha256:$(printf '0%.0s' {1..64})"
run_case
[[ $status != 0 && ! -s $MOCK_LOG ]] || fail 'script divergente deveria bloquear antes do Docker'
echo 'PASS identidade do publicador divergente'

setup_case operacional
operational_arg="sha256:$(printf '0%.0s' {1..64})"
run_case
[[ $status != 0 && ! -s $MOCK_LOG ]] || fail 'conjunto operacional divergente deveria bloquear antes do Docker'
echo 'PASS identidade operacional divergente'

setup_case imagem
export MOCK_IMAGE_DIVERGES=1
run_case
[[ $status != 0 && ! -s $case_dir/receipt ]] || fail 'imagem divergente deveria bloquear'
echo 'PASS imagem divergente'

setup_case orquestrador
export MOCK_ORCHESTRATOR_FAIL=1
run_case
[[ $status != 0 && ! -s $case_dir/receipt ]] || fail 'falha transacional não deve emitir recibo'
grep -Fxq 'PWA_GESTOR_IMAGE=nginx:1.27-alpine' "$deploy/homologacao.env" || fail 'falha transacional alterou o Gestor persistido'
echo 'PASS falha transacional sem recibo'

setup_case sem-jq
RUN_PATH=$(make_restricted_bin jq)
run_case
unset RUN_PATH
[[ $status != 0 && ! -s $case_dir/receipt && ! -s $MOCK_LOG ]] || fail 'ausência de jq deveria falhar antes do Docker e sem recibo'
grep -q 'Dependência obrigatória ausente: jq' "$case_dir/stderr" || fail 'erro de jq deveria ser objetivo'
[[ ! -e $deploy/publicacao-state && ! -e $deploy/.publicacao.lock ]] || fail 'ausência de jq alterou estado operacional'
echo 'PASS ausência de jq falha no preflight'

setup_case sem-curl
RUN_PATH=$(make_restricted_bin curl)
run_case
unset RUN_PATH
[[ $status != 0 && ! -s $case_dir/receipt && ! -s $MOCK_LOG ]] || fail 'ausência de curl deveria falhar antes do Docker e sem recibo'
grep -q 'Dependência obrigatória ausente: curl' "$case_dir/stderr" || fail 'erro de curl deveria ser objetivo'
[[ ! -e $deploy/publicacao-state && ! -e $deploy/.publicacao.lock ]] || fail 'ausência de curl alterou estado operacional'
echo 'PASS ausência de dependência crítica falha no preflight'

setup_case recibo
export MOCK_JQ_FAIL_RECEIPT=1
run_case
[[ $status != 0 && ! -s $case_dir/receipt ]] || fail 'falha de serialização não deve emitir recibo parcial'
grep -q 'emissão do recibo v4 falhou' "$case_dir/stderr" || fail 'falha de recibo deveria ser registrada'
grep -q "^release=$release$" "$deploy/publicacao-state/current" || fail 'release ativa deveria permanecer identificável'
grep -q "^image=$image_id$" "$deploy/publicacao-state/current" || fail 'imagem ativa deveria permanecer identificável'
grep -q "^manager_image=$manager_image_id$" "$deploy/publicacao-state/current" || fail 'imagem do Gestor deveria permanecer identificável'
grep -Fxq "PWA_GESTOR_IMAGE=$manager_image_id" "$deploy/homologacao.env" || fail 'Gestor consolidado deveria permanecer persistido'
[[ -s $deploy/publicacao-state/migrations-ledger ]] || fail 'ledger deveria permanecer consistente'
echo 'PASS falha após ativação sem recibo falso'

echo 'Contrato do publicador reconciliado: 10/10 cenários aprovados.'
