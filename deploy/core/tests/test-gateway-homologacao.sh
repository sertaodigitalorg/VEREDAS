#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
image=${GATEWAY_TEST_IMAGE:-nginx:1.27-alpine}
directory=$(mktemp -d)
network=
gateway=
core=

cleanup() {
    local result=$?
    for container in "$gateway" "$core"; do
        if [[ -n $container ]] && ! docker rm -f "$container" > /dev/null; then
            echo 'Falha ao remover container temporário.' >&2
            result=1
        fi
    done
    if [[ -n $network ]] && ! docker network rm "$network" > /dev/null; then
        echo 'Falha ao remover rede temporária.' >&2
        result=1
    fi
    rm -f -- "$directory/open" "$directory/core.conf"
    rmdir -- "$directory"
    trap - EXIT
    exit "$result"
}
trap cleanup EXIT

chmod 755 "$directory"
cat > "$directory/core.conf" <<'NGINX'
server {
    listen 80;
    location = /health { return 200 '{"status":"ok"}'; }
    location = /pt_BR/login { return 200 'login'; }
    location = /main-test.js { return 200 'manager-bundle'; }
    location / { return 200 'core'; }
}
NGINX

network=$(docker network create "veredas-gateway-test-$$-$RANDOM")
core=$(docker run --pull never --rm -d --network "$network" --network-alias core-web --network-alias veredas-pwa-gestor \
    --mount "type=bind,source=$directory/core.conf,destination=/etc/nginx/conf.d/default.conf,readonly" "$image")
gateway=$(docker run --pull never --rm -d --network "$network" \
    --mount "type=bind,source=$root/deploy/core/gateway-homologacao.conf,destination=/etc/nginx/conf.d/default.conf,readonly" \
    --mount "type=bind,source=$directory,destination=/var/run/veredas,readonly" "$image")

check() {
    local port=$1 path=$2 expected=$3 status
    status=$(docker exec "$gateway" sh -c "wget -S -O /dev/null http://127.0.0.1:$port$path 2>&1 || true" |
        sed -n 's/^  HTTP\/1\.[01] \([0-9][0-9][0-9]\).*/\1/p' | tail -n 1)
    if [[ $status != "$expected" ]]; then
        echo "Resposta inesperada para $port$path: ${status:-sem resposta}; esperado $expected." >&2
        return 1
    fi
}

ready=false
for ((attempt=0; attempt<30; attempt++)); do
    if docker exec "$gateway" wget -q -O /dev/null http://127.0.0.1:8081/health; then
        ready=true
        break
    fi
    sleep 1
done
if [[ $ready != true ]]; then
    docker logs "$gateway" >&2
    echo 'O gateway temporário não iniciou.' >&2
    exit 1
fi

check 80 /health 503
check 80 /canais/gestor/main-test.js 503
check 8081 /health 200
check 8081 /pt_BR/login 200
check 8081 /qualquer 404
status=$(docker exec "$gateway" sh -c 'wget -S --post-data=x -O /dev/null http://127.0.0.1:8081/pt_BR/login 2>&1 || true' |
    sed -n 's/^  HTTP\/1\.[01] \([0-9][0-9][0-9]\).*/\1/p' | tail -n 1)
if [[ $status != 403 ]]; then
    echo "A sonda privada deveria negar POST; recebido ${status:-sem resposta}." >&2
    exit 1
fi
printf 'open\n' > "$directory/open"
check 80 /health 200
bundle=$(docker exec "$gateway" wget -q -O - http://127.0.0.1/canais/gestor/main-test.js)
[[ $bundle == manager-bundle ]] || { echo 'O gateway perdeu o caminho do JS do Gestor.' >&2; exit 1; }
rm -- "$directory/open"
check 80 /health 503
docker restart "$gateway" > /dev/null
check 80 /health 503
echo 'Bloqueio persistente e sondas privadas do gateway verificados.'
