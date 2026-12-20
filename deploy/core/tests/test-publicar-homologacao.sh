#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
source_script="$root/deploy/core/publicar-homologacao.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mock_bin="$tmp/bin"
mkdir -p "$mock_bin"

cat > "$mock_bin/docker" <<'MOCK_DOCKER'
#!/usr/bin/env bash
set -euo pipefail
printf 'docker %s\n' "$*" >> "$MOCK_LOG"
if [[ ${1:-} == compose ]]; then
    shift
    while [[ $# -gt 0 ]]; do
        case $1 in
            --project-name|--env-file|-f) shift 2 ;;
            *) break ;;
        esac
    done
    command_name=${1:-}
    shift || true
    case $command_name in
        config)
            if [[ " $* " == *" --format json "* ]]; then
                printf '%s\n' '{"services":{"core-web":{"environment":{"DEFAULT_URI":"https://homologacao.example.invalid"}}}}'
            fi
            ;;
        ps)
            if [[ " $* " == *" -q "* ]]; then
                count_file="$MOCK_STATE_DIR/ps-count"
                count=$(cat "$count_file" 2>/dev/null || echo 0)
                count=$((count + 1))
                echo "$count" > "$count_file"
                if [[ $count -eq 1 ]]; then
                    echo previous-container
                else
                    echo candidate-container
                fi
            else
                echo 'mock compose ps'
            fi
            ;;
        up)
            if [[ " $* " == *" core-web "* ]]; then
                if [[ ${CORE_IMAGE:-} == *":retorno" ]]; then
                    echo 'activate retorno' >> "$MOCK_LOG"
                else
                    echo 'activate candidate' >> "$MOCK_LOG"
                fi
            fi
            ;;
        run)
            if [[ " $* " == *" doctrine:migrations:migrate "* ]]; then
                echo migrate >> "$MOCK_LOG"
                if [[ ${MOCK_FAIL_MIGRATIONS:-0} == 1 ]]; then
                    exit 1
                fi
            elif [[ " $* " == *" doctrine:schema:validate "* ]]; then
                echo schema-validate >> "$MOCK_LOG"
            fi
            ;;
        exec)
            if [[ "$*" == *to_regclass* ]]; then
                echo adoption-check >> "$MOCK_LOG"
                if [[ ${MOCK_UNREGISTERED_SCHEMA:-0} != 1 ]]; then
                    echo 'doctrine_migration_versions'
                fi
            elif [[ "$*" == *pg_tables* ]]; then
                if [[ ${MOCK_UNREGISTERED_SCHEMA:-0} == 1 ]]; then echo 10; else echo 3; fi
            elif [[ "$*" == *'count(*) FROM doctrine_migration_versions'* ]]; then
                echo 2
            else
                echo migration-versions >> "$MOCK_LOG"
                printf '%s\n' 'DoctrineMigrations\Version20261211115830' 'DoctrineMigrations\Version20261214130000'
            fi
            ;;
        stop)
            echo 'stop core-web' >> "$MOCK_LOG"
            ;;
    esac
    exit 0
fi
case ${1:-} in
    image)
        if [[ ${2:-} == load ]]; then
            cat >/dev/null
            echo 'image load' >> "$MOCK_LOG"
        elif [[ ${2:-} == inspect ]]; then
            echo "$EXPECTED_IMAGE_ID"
        fi
        ;;
    inspect)
        container=${@: -1}
        if [[ $container == previous-container ]]; then
            printf 'sha256:%064d\n' 0 | tr '0' '1'
        elif [[ ${MOCK_DIVERGENT_RUNNING:-0} == 1 ]]; then
            printf 'sha256:%064d\n' 0 | tr '0' '2'
        else
            echo "$EXPECTED_IMAGE_ID"
        fi
        ;;
    tag)
        echo 'docker tag retorno' >> "$MOCK_LOG"
        ;;
esac
MOCK_DOCKER

cat > "$mock_bin/curl" <<'MOCK_CURL'
#!/usr/bin/env bash
set -euo pipefail
printf 'curl %s\n' "$*" >> "$MOCK_LOG"
case "$*" in
    *'/health'*)
        if [[ ${MOCK_FAIL_HEALTH:-0} == 1 ]]; then
            exit 22
        fi
        echo '{"status":"ok"}'
        ;;
    *'/pt_BR/login'*)
        echo 200
        ;;
    *)
        exit 2
        ;;
esac
MOCK_CURL
chmod +x "$mock_bin/docker" "$mock_bin/curl"

release=$(printf 'a%.0s' {1..40})
image_id="sha256:$(printf 'b%.0s' {1..64})"
package_file="$tmp/core.tar.gz"
printf 'pacote sintetico do contrato de implantacao\n' > "$package_file"
package_sha256="sha256:$(sha256sum -- "$package_file" | awk '{print $1}')"
script_sha256="sha256:$(sha256sum -- "$source_script" | awk '{print $1}')"

fail() {
    echo "FALHA: $1" >&2
    echo '--- log simulado ---' >&2
    cat "$MOCK_LOG" >&2 || true
    echo '--- stderr do script ---' >&2
    cat "$case_dir/stderr" >&2 || true
    exit 1
}

assert_status() {
    [[ $status -eq $1 ]] || fail "status esperado $1, obtido $status"
}

assert_log_contains() {
    grep -Fq -- "$1" "$MOCK_LOG" || fail "log nao contem: $1"
}

assert_log_not_contains() {
    if grep -Fq -- "$1" "$MOCK_LOG"; then
        fail "log nao deveria conter: $1"
    fi
}

setup_case() {
    case_dir="$tmp/$1"
    deploy_dir="$case_dir/deploy"
    mkdir -p "$deploy_dir" "$case_dir/state"
    cp -- "$source_script" "$deploy_dir/publicar-homologacao.sh"
    : > "$deploy_dir/homologacao.env"
    export MOCK_LOG="$case_dir/mock.log"
    export MOCK_STATE_DIR="$case_dir/state"
    export EXPECTED_IMAGE_ID="$image_id"
    export MOCK_FAIL_MIGRATIONS=0
    export MOCK_FAIL_HEALTH=0
    export MOCK_DIVERGENT_RUNNING=0
    export MOCK_UNREGISTERED_SCHEMA=0
    : > "$MOCK_LOG"
    package_sha256_arg=$package_sha256
    script_sha256_arg=$script_sha256
}

run_case() {
    input_file="$case_dir/input"
    {
        printf '%s %s %s %s\n' "$release" "$image_id" "$package_sha256_arg" "$script_sha256_arg"
        cat -- "$package_file"
    } > "$input_file"
    set +e
    PATH="$mock_bin:$PATH" bash "$deploy_dir/publicar-homologacao.sh" < "$input_file" > "$case_dir/receipt" 2> "$case_dir/stderr"
    status=$?
    set -e
}

setup_case sucesso
run_case
assert_status 0
[[ $(wc -l < "$case_dir/receipt") -eq 1 ]] || fail 'recibo deve ter uma unica linha JSON'
jq -e --arg release "$release" --arg image_id "$image_id" --arg package_sha256 "$package_sha256" --arg script_sha256 "$script_sha256" '.status == "success" and .release == $release and .image_id == $image_id and .package_sha256 == $package_sha256 and .deployment_contract_version == 2 and .deployment_script_sha256 == $script_sha256 and .migrations_result == "success" and (.migration_versions | length) == 2 and .healthcheck_result == "success" and .login_result == "success"' "$case_dir/receipt" >/dev/null || fail 'recibo estruturado invalido'
load_line=$(grep -n '^image load$' "$MOCK_LOG" | head -1 | cut -d: -f1)
migrate_line=$(grep -n '^migrate$' "$MOCK_LOG" | head -1 | cut -d: -f1)
schema_line=$(grep -n '^schema-validate$' "$MOCK_LOG" | head -1 | cut -d: -f1)
activate_line=$(grep -n '^activate candidate$' "$MOCK_LOG" | head -1 | cut -d: -f1)
[[ $load_line -lt $migrate_line && $migrate_line -lt $schema_line && $schema_line -lt $activate_line ]] || fail 'ordem load -> migrations -> schema -> ativacao nao respeitada'
echo 'PASS sucesso com recibo, migrations e ordem do contrato'

setup_case checksum-divergente
package_sha256_arg="sha256:$(printf '0%.0s' {1..64})"
run_case
[[ $status -ne 0 ]] || fail 'checksum divergente deveria falhar'
assert_log_not_contains 'image load'
assert_log_not_contains 'migrate'
[[ ! -s $case_dir/receipt ]] || fail 'checksum divergente nao deve gerar recibo'
echo 'PASS checksum divergente bloqueia antes do docker load'

setup_case script-divergente
script_sha256_arg="sha256:$(printf '0%.0s' {1..64})"
run_case
[[ $status -ne 0 ]] || fail 'script divergente deveria falhar'
[[ ! -s $MOCK_LOG ]] || fail 'script divergente nao deve chamar Docker'
[[ ! -s $case_dir/receipt ]] || fail 'script divergente nao deve gerar recibo'
echo 'PASS script instalado divergente bloqueia antes de qualquer alteracao'

setup_case falha-migrations
export MOCK_FAIL_MIGRATIONS=1
run_case
[[ $status -ne 0 ]] || fail 'falha de migrations deveria falhar'
assert_log_contains 'migrate'
assert_log_not_contains 'schema-validate'
assert_log_not_contains 'activate candidate'
[[ ! -s $case_dir/receipt ]] || fail 'falha de migrations nao deve gerar recibo'
echo 'PASS falha de migrations bloqueia schema e ativacao'

setup_case falha-health
export MOCK_FAIL_HEALTH=1
run_case
[[ $status -ne 0 ]] || fail 'falha de health deveria falhar'
assert_log_contains 'activate candidate'
assert_log_contains 'docker tag retorno'
assert_log_contains 'activate retorno'
[[ ! -s $case_dir/receipt ]] || fail 'falha de health nao deve gerar recibo'
echo 'PASS falha de health retorna a imagem anterior'

setup_case imagem-execucao-divergente
export MOCK_DIVERGENT_RUNNING=1
run_case
[[ $status -ne 0 ]] || fail 'imagem em execucao divergente deveria falhar'
assert_log_contains 'activate retorno'
[[ ! -s $case_dir/receipt ]] || fail 'imagem divergente nao deve gerar recibo'
echo 'PASS imagem em execucao divergente bloqueia e retorna'

setup_case banco-sem-registro
export MOCK_UNREGISTERED_SCHEMA=1
run_case
[[ $status -ne 0 ]] || fail 'banco sem registro de migrations deveria falhar'
assert_log_contains 'adoption-check'
assert_log_not_contains 'migrate'
assert_log_not_contains 'activate candidate'
[[ ! -s $case_dir/receipt ]] || fail 'banco sem registro nao deve gerar recibo'
echo 'PASS banco existente sem registro exige adocao da baseline'

echo 'Contrato de implantacao: 7/7 cenarios aprovados.'
