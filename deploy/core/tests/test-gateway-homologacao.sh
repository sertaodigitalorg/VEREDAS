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
    rm -f -- "$directory/open" "$directory/core.conf" "$directory/headers"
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
    location = /main-test.js { default_type application/javascript; return 200 "/* $host */"; }
    location = /assets/site.css { default_type text/css; return 200 "/* $host $arg_v */"; }
    location = /manifest.webmanifest { default_type application/manifest+json; return 200 '{"name":"$host"}'; }
    location / { return 200 'core'; }
}
NGINX

network=$(docker network create "veredas-gateway-test-$$-$RANDOM")
channels=(aluno motorista supervisor gestor)
aliases=()
for channel in "${channels[@]}"; do
    aliases+=(--network-alias "veredas-pwa-$channel")
done
core=$(docker run --pull never --rm -d --network "$network" --network-alias core-web "${aliases[@]}" \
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

check_resource() {
    local path=$1 mime=$2 expected=$3 response
    response=$(docker exec "$gateway" wget -S -O - "http://127.0.0.1$path" 2>"$directory/headers")
    if ! grep -Fqi "Content-Type: $mime" "$directory/headers" || [[ $response != "$expected" ]]; then
        echo "Conteúdo ou MIME incorreto em $path (esperado $mime)." >&2
        return 1
    fi
}

check_closed() {
    local channel
    check 80 /health 503
    for channel in "${channels[@]}"; do
        check 80 "/canais/$channel/main-test.js" 503
    done
}

check_closed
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
for channel in "${channels[@]}"; do
    prefix="/canais/$channel"
    host="veredas-pwa-$channel"
    check_resource "$prefix/main-test.js" application/javascript "/* $host */"
    check_resource "$prefix/assets/site.css?v=42" text/css "/* $host 42 */"
    check_resource "$prefix/manifest.webmanifest" application/manifest+json "{\"name\":\"$host\"}"
done
rm -- "$directory/open"
check_closed
docker restart "$gateway" > /dev/null
check_closed
echo 'Bloqueio persistente e sondas privadas do gateway verificados.'
