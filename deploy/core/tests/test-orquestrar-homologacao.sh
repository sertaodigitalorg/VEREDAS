#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
directory=$(mktemp -d)
state="$directory/state"
controller="$directory/orquestrar-homologacao.sh"
actions="$directory/operacoes-homologacao.sh"
release=0123456789012345678901234567890123456789
image=sha256:0123456789012345678901234567890123456789012345678901234567890123
manager_image=sha256:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff

cleanup() {
    local result=$?
    rm -rf -- "$state/active" "$state/history"
    rm -f -- "$state/lock" "$state/log" "$state/gate"
    rmdir -- "$state"
    rm -f -- "$controller" "$actions"
    rmdir -- "$directory"
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

mkdir -m 700 -- "$state"
cp -- "$root/deploy/core/orquestrar-homologacao.sh" "$controller"
cat > "$actions" <<'ACTIONS'
#!/usr/bin/env bash
set -euo pipefail
step=$1
state=$5
[[ $4 =~ ^sha256:[0-9a-f]{64}$ ]]
printf '%s\n' "$step" >> "$state/log"
if [[ $step != preparar && $step != bloquear && $step != liberar ]]; then
    [[ $(<"$state/gate") == blocked ]]
fi
if [[ ${TEST_FAIL_RECOVERY:-} == yes && $step == recuperar_migracao_falha ]]; then exit 1; fi
if [[ ${TEST_FAIL_AT:-} == "$step" ]]; then exit 1; fi
case "$step" in
    bloquear) printf blocked > "$state/gate" ;;
    liberar)
        printf open > "$state/gate"
        if [[ ${TEST_FAIL_AT:-} == liberar_depois ]]; then exit 1; fi
        ;;
esac
ACTIONS
chmod 700 "$actions"

reset_state() {
    rm -rf -- "$state/active" "$state/history"
    rm -f -- "$state/log" "$state/gate"
}

check_log() {
    local expected=$1 actual
    actual=$(paste -sd ',' "$state/log")
    if [[ $actual != "$expected" ]]; then
        printf 'Sequência inesperada: %s\nEsperada: %s\n' "$actual" "$expected" >&2
        exit 1
    fi
}

run_case() {
    local failure=$1 expected=$2 expected_status=$3 status=0
    reset_state
    TEST_FAIL_AT="$failure" bash "$controller" "$release" "$image" "$manager_image" "$state" > /dev/null 2>&1 || status=$?
    [[ $status == "$expected_status" ]] || { echo "Código inesperado: $status." >&2; exit 1; }
    check_log "$expected"
}

run_case '' 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,ativar,testar,liberar' 0
[[ $(<"$state/gate") == open && ! -e $state/active && -d $state/history ]]
[[ $(find "$state/history" -mindepth 2 -maxdepth 2 -name phase | wc -l) == 1 ]]

run_case preparar 'preparar' 1
[[ ! -e $state/gate && ! -e $state/active && -d $state/history ]]

run_case bloquear 'preparar,bloquear' 1
[[ ! -e $state/gate && -d $state/active ]]

run_case backup 'preparar,bloquear,parar,backup,recuperar_sem_migracao,liberar' 1
[[ $(<"$state/gate") == open && ! -e $state/active ]]

run_case simular 'preparar,bloquear,parar,backup,validar_backup,simular,recuperar_sem_migracao,liberar' 1
[[ $(<"$state/gate") == open && ! -e $state/active ]]

run_case migrar 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,recuperar_migracao_falha,liberar' 1
[[ $(<"$state/gate") == open && ! -e $state/active ]]

run_case registrar 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,recuperar_pos_migracao,liberar' 1
[[ $(<"$state/gate") == open && ! -e $state/active ]]

run_case testar 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,ativar,testar,recuperar_pos_migracao,liberar' 1
[[ $(<"$state/gate") == open && ! -e $state/active ]]

reset_state
status=0
TEST_FAIL_AT=migrar TEST_FAIL_RECOVERY=yes bash "$controller" "$release" "$image" "$manager_image" "$state" > /dev/null 2>&1 || status=$?
[[ $status == 1 && $(<"$state/gate") == blocked && -d $state/active ]]
check_log 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,recuperar_migracao_falha'

run_case liberar 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,ativar,testar,liberar' 1
[[ $(<"$state/gate") == blocked && -d $state/active ]]

run_case liberar_depois 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,ativar,testar,liberar' 1
[[ $(<"$state/gate") == open && -d $state/active ]]
if bash "$controller" "$release" "$image" "$manager_image" "$state" > /dev/null 2>&1; then
    echo 'Transação interrompida deveria bloquear outra publicação.' >&2
    exit 1
fi
check_log 'preparar,bloquear,parar,backup,validar_backup,simular,migrar,registrar,ativar,testar,liberar'

reset_state
mkdir -- "$state/active"
printf 'migrar\n' > "$state/active/phase"
printf blocked > "$state/gate"
if bash "$controller" "$release" "$image" "$manager_image" "$state" > /dev/null 2>&1; then
    echo 'Transação interrompida deveria bloquear outra publicação.' >&2
    exit 1
fi
[[ $(<"$state/gate") == blocked && ! -e $state/log ]]

reset_state
chmod 722 "$actions"
status=0
bash "$controller" "$release" "$image" "$manager_image" "$state" > /dev/null 2>&1 || status=$?
chmod 700 "$actions"
[[ $status != 0 && ! -e $state/log ]] || { echo 'Operações inseguras deveriam ser recusadas.' >&2; exit 1; }
echo 'Sequência, recuperação, abertura incerta e transação pendente verificadas com operações simuladas.'
