#!/usr/bin/env bash
set -euo pipefail
umask 077
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd)
app_source=
for candidate in "$root/VEREDAS-Core/apps/core-web" "$root/.worktrees/core-doctrine-migrations/apps/core-web" "$root/../../.worktrees/core-doctrine-migrations/apps/core-web"; do
  if [[ -f $candidate/migrations/Version20261211115830.php ]]; then app_source=$candidate; break; fi
done
[[ -n $app_source ]] || { echo 'App do Core com baseline nao encontrado.' >&2; exit 1; }
for command in docker curl sha256sum; do command -v "$command" > /dev/null || { echo "Comando ausente: $command" >&2; exit 1; }; done
docker image inspect postgres:16 > /dev/null
docker image inspect nginx:1.27-alpine > /dev/null
directory=$(mktemp -d)
install="$directory/install"
mkdir -p "$install"
chmod 700 "$directory" "$install"
mkdir -p "$directory/bin"
cat > "$directory/bin/jq" <<'MOCK_JQ'
#!/usr/bin/env python3
import json, sys
if "-R" in sys.argv:
    print(json.dumps([line for line in sys.stdin.read().splitlines() if line]))
    raise SystemExit(0)
values, json_values = {}, {}
args = iter(sys.argv[1:])
for arg in args:
    if arg == "--arg":
        key, raw = next(args), next(args); values[key] = raw
    elif arg == "--argjson":
        key, raw = next(args), next(args); json_values[key] = json.loads(raw)
if "core" in values:
    result = {"core":{"state":"deployed","image_id":values["core"]},
              "gateway":{"state":"preserved","image_id":values["gateway"]},
              "postgres":{"state":"preserved","image_id":values["postgres"]},
              "pwas":{name:{"state":"deployed" if name == "gestor" else "preserved","image_id":values[name]}
                      for name in ("aluno","motorista","supervisor","gestor")}}
else:
    result = dict(values); result.update(json_values)
print(json.dumps(result, separators=(",", ":")))
MOCK_JQ
chmod +x "$directory/bin/jq"
export PATH="$directory/bin:$PATH"
project="veredas-test-pub-$$-${directory##*.}"
project=${project,,}
port=$((21000 + RANDOM % 1000))
origin=http://127.0.0.1:$port
db_volume="${project}-db"
files_volume="${project}-checklists"
test_release() { printf '%s\n' "$project/$1" | sha1sum | cut -d' ' -f1; }
release1=$(test_release adoption)
release2=$(test_release normal)
release3=$(test_release transactional)
release4=$(test_release physical)
release5=$(test_release subsequent)
sentinel=
state="$install/publicacao-state"
cleanup() {
  local result=$? volume
  if [[ -d $install ]]; then
    docker compose --project-name "$pwa_project" --env-file "$install/homologacao.env" -f "$directory/pwa/compose.yaml" down --remove-orphans > /dev/null 2>&1 || true
    CORE_IMAGE=dummy HOMOLOGACAO_DB_VOLUME=$db_volume HOMOLOGACAO_CHECKLIST_VOLUME=$files_volume docker compose --project-name "$project" --env-file "$install/homologacao.env" -f "$install/compose.yaml" -f "$install/compose.gateway.yaml" down --remove-orphans > /dev/null 2>&1 || true
  fi
  while IFS= read -r volume; do
    [[ $volume == "$project"-* ]] || continue
    docker volume rm "$volume" > /dev/null || result=1
  done < <(docker volume ls -q)
  if [[ -n $sentinel ]]; then
    if ! docker volume inspect "$sentinel" > /dev/null; then
      echo 'A limpeza do teste removeu volume fora do projeto.' >&2
      result=1
    else
      docker volume rm "$sentinel" > /dev/null || result=1
    fi
  fi
  docker image rm "veredas-core-homologacao:$release1" "veredas-core-homologacao:$release2" "veredas-core-homologacao:$release3" "veredas-core-homologacao:$release4" "veredas-core-homologacao:$release5" \
    "veredas-pwa-gestor:$release1" "veredas-pwa-gestor:$release2" "veredas-pwa-gestor:$release3" "veredas-pwa-gestor:$release4" "veredas-pwa-gestor:$release5" \
    "veredas-test-core:$project-anterior" "veredas-test-core:$project-baseline-versao" "veredas-test-core:$project-baseline-hash" > /dev/null 2>&1 || true
  rm -rf "$directory"
  trap - EXIT
  exit "$result"
}
trap cleanup EXIT
build_image() {
  local tag=$1
  local mode=$2
  local ctx="$directory/build-$mode"
  mkdir -p "$ctx/app"
  if [[ $mode == candidato ]]; then
    tar -C "$app_source" --exclude=./vendor --exclude=./var --exclude=./.git --exclude=./node_modules -cf - . |
      tar -C "$ctx/app" -xf -
    # O submódulo em checkout Windows pode ter CRLF; a imagem deve conter os bytes Git.
    sed -i 's/\r$//' "$ctx/app/migrations"/Version*.php
    cp "$root/deploy/core/apache.conf" "$ctx/apache.conf"
    cat > "$ctx/Dockerfile" <<'DOCKERFILE'
FROM php:8.4-apache-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends git unzip libicu-dev libpq-dev libsqlite3-dev libzip-dev && docker-php-ext-install intl opcache pdo_pgsql pdo_sqlite zip && rm -rf /var/lib/apt/lists/* && a2enmod rewrite
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
COPY apache.conf /etc/apache2/sites-available/000-default.conf
WORKDIR /app
COPY app/ ./
RUN chmod -R a+rX,go-w /app
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-interaction --prefer-dist --no-scripts --optimize-autoloader && APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console importmap:install && APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console sass:build && APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console asset-map:compile && rm -rf var/cache && mkdir -p var/private/driver-checklists && chown -R www-data:www-data var
RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" && printf 'variables_order=EGPCS\nexpose_php=Off\n' > "$PHP_INI_DIR/conf.d/veredas.ini"
DOCKERFILE
  else
    printf 'FROM veredas-core-homologacao:%s\n' "$release1" > "$ctx/Dockerfile"
    case $mode in
    anterior)
      printf '%s\n' "RUN rm -rf /app/migrations && rm -f /app/config/packages/doctrine_migrations.yaml && sed -i '/DoctrineMigrationsBundle/d' /app/config/bundles.php" >> "$ctx/Dockerfile"
      ;;
    normal)
      printf '%s\n' "RUN echo '# publicacao normal' >> /app/public/robots.txt" >> "$ctx/Dockerfile"
      ;;
    normal2)
      printf '%s\n' "RUN echo '# publicacao subsequente distinta' >> /app/public/robots.txt" >> "$ctx/Dockerfile"
      ;;
    ruim)
      mkdir -p "$ctx/app/migrations"
      cat > "$ctx/app/migrations/Version20990102000000.php" <<'PHP'
<?php
declare(strict_types=1);
namespace DoctrineMigrations;
use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;
final class Version20990102000000 extends AbstractMigration
{
    public function getDescription(): string { return 'Migracao sintetica com falha.'; }
    public function up(Schema $schema): void { $this->addSql('CREATE TABLE publicacao_probe_ruim (id INT PRIMARY KEY)'); $this->addSql('INSERT INTO tabela_inexistente VALUES (1)'); }
    public function down(Schema $schema): void { $this->addSql('DROP TABLE publicacao_probe_ruim'); }
}
PHP
      ;;
    fisico)
      mkdir -p "$ctx/app/src/Entity" "$ctx/app/migrations"
      cat > "$ctx/app/src/Entity/PublicacaoProbe.php" <<'PHP'
<?php
declare(strict_types=1);
namespace App\Entity;
use Doctrine\ORM\Mapping as ORM;
#[ORM\Entity]
#[ORM\Table(name: 'publicacao_probe')]
class PublicacaoProbe
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;
    public function getId(): ?int { return $this->id; }
}
PHP
      cat > "$ctx/app/migrations/Version20990103000000.php" <<'PHP'
<?php
declare(strict_types=1);
namespace DoctrineMigrations;
use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;
final class Version20990103000000 extends AbstractMigration
{
    public function getDescription(): string { return 'Prova de publicacao fisica.'; }
    public function up(Schema $schema): void { $this->addSql('CREATE TABLE publicacao_probe (id INT GENERATED BY DEFAULT AS IDENTITY NOT NULL, PRIMARY KEY (id))'); }
    public function down(Schema $schema): void { $this->addSql('DROP TABLE publicacao_probe'); }
}
PHP
      ;;
    esac
    if [[ $mode == ruim || $mode == fisico ]]; then
      printf '%s\n' 'COPY --chmod=755 app/ /app/' >> "$ctx/Dockerfile"
    fi
  fi
  docker build --pull=false -q -t "$tag" "$ctx" > /dev/null
  docker image inspect --format '{{.Id}}' "$tag"
}
build_manager_image() {
  local tag=$1 marker=$2
  local ctx="$directory/build-manager-$marker"
  mkdir -p "$ctx"
  cat > "$ctx/Dockerfile" <<DOCKERFILE
FROM nginx:1.27-alpine
RUN printf '<!doctype html><main data-portal="manager">$marker</main>\n' > /usr/share/nginx/html/index.html
DOCKERFILE
  docker build --pull=false -q -t "veredas-pwa-gestor:$tag" "$ctx" > /dev/null
  docker image inspect --format '{{.Id}}' "veredas-pwa-gestor:$tag"
}
compose() { docker compose --project-name "$project" --env-file "$install/homologacao.env" -f "$install/compose.yaml" -f "$install/compose.gateway.yaml" "$@"; }
wait_url() { local url=$1 code=; for _ in $(seq 1 60); do code=$(curl -s -o /dev/null -w '%{http_code}' "$url" || true); [[ $code == 200 ]] && return 0; sleep 2; done; echo "Sem resposta 200 em $url" >&2; return 1; }
db_count() { docker exec "$(compose ps -q db)" psql -X -w -U veredas -d veredas -tAc "$1"; }
publish() {
  local release=$1 image_id=$2 package package_sha script_sha operational_sha manager_image_id
  manager_image_id=$(docker image inspect --format '{{.Id}}' "veredas-pwa-gestor:$release")
  package=$directory/$release.tar
  docker save "veredas-core-homologacao:$release" "veredas-pwa-gestor:$release" > "$package"
  package_sha="sha256:$(sha256sum "$package" | awk '{print $1}')"
  script_sha="sha256:$(sha256sum "$install/publicar-homologacao.sh" | awk '{print $1}')"
  operational_sha=$(bash "$install/identidade-operacional.sh" digest)
  { printf '%s %s %s %s %s %s\n' "$release" "$image_id" "$manager_image_id" "$package_sha" "$script_sha" "$operational_sha"; cat "$package"; } |
    bash "$install/publicar-homologacao.sh" > "$directory/receipt-$release.json"
}
assert_sentinel_preserved() {
  [[ -n $sentinel ]] || { echo 'Volume historico sentinela nao foi criado.' >&2; exit 1; }
  docker volume inspect "$sentinel" > /dev/null
  [[ $(docker run --pull never --rm --network none --mount "type=volume,source=$sentinel,destination=/sentinel,readonly" --entrypoint sh postgres:16 -c 'cat /sentinel/marker') == historico ]] || { echo 'Volume historico concorrente foi alterado.' >&2; exit 1; }
  ! grep -Fxq "HOMOLOGACAO_DB_VOLUME=$sentinel" "$install/homologacao.env" || { echo 'Volume historico concorrente foi selecionado no ambiente.' >&2; exit 1; }
  ! grep -Fxq "db_volume=$sentinel" "$state/current" || { echo 'Volume historico concorrente foi selecionado como volume ativo.' >&2; exit 1; }
}
cp -a "$root/deploy/core/." "$install/"
mkdir -p "$directory/pwa"
cp "$root/deploy/pwa/compose.yaml" "$directory/pwa/compose.yaml"
# cp -a preserva o modo 777 da origem em /mnt/c e invalida a checagem de
# diretorio/arquivos protegidos do orquestrador; reaplicar apos a copia.
chmod 700 "$install"
find "$install" -type d -exec chmod 700 {} +
find "$install" -type f -exec chmod 600 {} +
chmod 700 "$install"/*.sh
mkdir -p "$install/gateway-state"
chmod 755 "$install/gateway-state"
printf 'open\n' > "$install/gateway-state/open"
cat > "$install/homologacao.env" <<'ENV'
POSTGRES_IMAGE=postgres:16
GATEWAY_IMAGE=nginx:1.27-alpine
PWA_ALUNO_IMAGE=nginx:1.27-alpine
PWA_MOTORISTA_IMAGE=nginx:1.27-alpine
PWA_SUPERVISOR_IMAGE=nginx:1.27-alpine
PWA_GESTOR_IMAGE=nginx:1.27-alpine
POSTGRES_PASSWORD=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
APP_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
ENV
pwa_project=${project}-pwa
printf 'PUBLIC_ORIGIN=%s\nGATEWAY_HTTP_PORT=%s\nHOMOLOGACAO_DB_VOLUME=%s\nHOMOLOGACAO_CHECKLIST_VOLUME=%s\nHOMOLOGACAO_FRONTEND_NETWORK=%s_frontend\nHOMOLOGACAO_BACKEND_NETWORK=%s_backend\nPWA_PROJECT_NAME=%s\n' "$origin" "$port" "$db_volume" "$files_volume" "$project" "$project" "$pwa_project" >> "$install/homologacao.env"
chmod 600 "$install/homologacao.env"
printf 'PROJECT_NAME=%s\nENV_FILE=homologacao.env\nGATEWAY_STATE_DIR=gateway-state\nREVERSIBLE_FILE=migracoes-reversiveis.txt\n' "$project" > "$install/homologacao-operacoes.conf"
: > "$install/migracoes-reversiveis.txt"
chmod 600 "$install/migracoes-reversiveis.txt"
docker volume create "$db_volume" > /dev/null
docker volume create "$files_volume" > /dev/null
sentinel=$(docker volume create "veredas-homologacao-db-recovery-$project")
docker run --pull never --rm --network none --mount "type=volume,source=$sentinel,destination=/sentinel" --entrypoint sh postgres:16 -c 'printf historico > /sentinel/marker'
export HOMOLOGACAO_DB_VOLUME=$db_volume
export HOMOLOGACAO_CHECKLIST_VOLUME=$files_volume
candidate_id=$(build_image "veredas-core-homologacao:$release1" candidato)
previous_id=$candidate_id
normal_id=$(build_image "veredas-core-homologacao:$release2" normal)
bad_id=$(build_image "veredas-core-homologacao:$release3" ruim)
physical_id=$(build_image "veredas-core-homologacao:$release4" fisico)
subsequent_id=$(build_image "veredas-core-homologacao:$release5" normal2)
manager2_id=$(build_manager_image "$release2" gestor-candidato-2)
manager3_id=$(build_manager_image "$release3" gestor-candidato-3)
manager4_id=$(build_manager_image "$release4" gestor-candidato-4)
manager5_id=$(build_manager_image "$release5" gestor-candidato-5)
initial_manager_id=$(docker image inspect --format '{{.Id}}' nginx:1.27-alpine)
[[ $manager2_id != "$manager3_id" && $manager2_id != "$manager4_id" && $manager3_id != "$manager4_id" ]] || { echo 'Imagens candidatas do Gestor nao sao distintas.' >&2; exit 1; }
[[ $manager2_id != "$initial_manager_id" && $manager2_id != "$normal_id" ]] || { echo 'Gestor candidato nao difere do anterior ou do Core.' >&2; exit 1; }
[[ $subsequent_id != "$normal_id" && $manager5_id != "$manager2_id" && $manager5_id != "$subsequent_id" ]] || { echo 'Publicacao subsequente nao usa IDs distintos de Core e Gestor.' >&2; exit 1; }
export CORE_IMAGE=$previous_id
compose up -d --wait --wait-timeout 120 db
compose run --rm --no-deps --user www-data -T core-web php bin/console doctrine:migrations:migrate --no-interaction
compose up -d --wait --wait-timeout 150 --no-deps core-web gateway
docker compose --project-name "$pwa_project" --env-file "$install/homologacao.env" -f "$directory/pwa/compose.yaml" up -d --wait --wait-timeout 120
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
docker exec "$(compose ps -q core-web)" sh -c 'printf antes > /app/var/private/driver-checklists/prova.txt'
docker exec "$(compose ps -q db)" psql -X -w -U veredas -d veredas -v ON_ERROR_STOP=1 -c "INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Usuario Teste', 'teste-publicacao', 'teste@example.invalid', 'sintetico', '[]');"
initial_user_id=$(db_count "SELECT id FROM core_user WHERE username = 'teste-publicacao'")
if ! [[ $initial_user_id =~ ^[0-9]+$ ]]; then echo 'Usuario inicial sem ID numerico.' >&2; exit 1; fi
[[ $(db_count "SELECT pg_get_serial_sequence('public.core_user', 'id')") == public.core_user_id_seq ]] || { echo 'Sequencia de core_user nao identificada.' >&2; exit 1; }
initial_sequence_state=$(db_count "SELECT last_value || ':' || is_called FROM public.core_user_id_seq")
[[ $initial_sequence_state == "$initial_user_id:true" ]] || { echo 'Estado inicial da sequencia de core_user inesperado.' >&2; exit 1; }
initial_sequence_inventory=$(db_count "SELECT string_agg(c.relname, ',' ORDER BY c.relname) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'S'")
[[ $initial_sequence_inventory == *core_user_id_seq* ]] || { echo 'Inventario inicial de sequencias PostgreSQL incompleto.' >&2; exit 1; }
mkdir -p "$state"
chmod 700 "$state"
cat > "$directory/historical-ledger" <<'LEDGER'
DoctrineMigrations\Version20261211115830	747287dd882d7297a0a86294c3ee9cfbbb6f18f20590d7ec4779b1a4c508412d
DoctrineMigrations\Version20261214130000	e23df495d0fc0fa2b83c78122b5aaa0f0a66f2d3c698abbeb68e097b101cb906
DoctrineMigrations\Version20261214211653	7696a46c29f3b35e76b5d6680e0db726d77895a56c993cb369a057910d7bd8b6
LEDGER
# O banco inicial executa todas as migrations da imagem anterior da fixture.
# Derivar as entradas a partir dos bytes da imagem, nao do banco, e conferir
# a correspondencia exata com o catalogo Doctrine antes de registrar o estado.
docker run --pull never --rm --network none --read-only --entrypoint sh "$previous_id" -ec '
  for file in /app/migrations/Version*.php; do
    test -f "$file"
    name=${file##*/}
    digest=$(sha256sum "$file")
    printf "%s\t%s\n" "DoctrineMigrations\\${name%.php}" "${digest%% *}"
  done
' | LC_ALL=C sort > "$directory/fixture-ledger"
test -s "$directory/fixture-ledger"
grep -Fxf "$directory/historical-ledger" "$directory/fixture-ledger" |
  cmp -s "$directory/historical-ledger" - || { echo 'Hashes das tres migrations historicas divergiram na imagem.' >&2; exit 1; }
cut -f1 "$directory/fixture-ledger" > "$directory/fixture-versions"
db_count 'SELECT version FROM doctrine_migration_versions' | LC_ALL=C sort |
  cmp -s "$directory/fixture-versions" - || { echo 'Banco inicial diverge das migrations da imagem da fixture.' >&2; exit 1; }
cp "$directory/fixture-ledger" "$state/migrations-ledger"
assert_fixture_migrations() {
  db_count 'SELECT version FROM doctrine_migration_versions' | LC_ALL=C sort |
    cmp -s "$directory/fixture-versions" - || { echo 'Conjunto de migrations da fixture foi alterado.' >&2; return 1; }
  cmp -s "$directory/fixture-ledger" "$state/migrations-ledger" || { echo 'Ledger da fixture foi alterado.' >&2; return 1; }
}

# Prova direcionada do upgrade do estado de tres migrations ja registradas.
# Banco separado, dentro do PostgreSQL descartavel; nao altera o banco do
# cenario transacional nem pressupoe que uma versao mais antiga esteja aplicada.
upgrade_db=veredas_upgrade_fixture
upgrade_url="postgresql://veredas:$(sed -n 's/^POSTGRES_PASSWORD=//p' "$install/homologacao.env")@db:5432/$upgrade_db?serverVersion=16&charset=utf8"
upgrade_console() {
  CORE_IMAGE="$previous_id" compose run --rm --no-deps --user www-data -T \
    -e "DATABASE_URL=$upgrade_url" core-web php bin/console "$@" --no-interaction
}
upgrade_sql() { docker exec "$(compose ps -q db)" psql -X -w -U veredas -d "$upgrade_db" -v ON_ERROR_STOP=1 -tAc "$1"; }
docker exec "$(compose ps -q db)" createdb -U veredas "$upgrade_db"
while IFS=$'\t' read -r version digest; do
  upgrade_console doctrine:migrations:execute --up "$version" </dev/null
done < "$directory/historical-ledger"
cut -f1 "$directory/historical-ledger" > "$directory/historical-versions"
upgrade_sql 'SELECT version FROM doctrine_migration_versions' | LC_ALL=C sort |
  cmp -s "$directory/historical-versions" - || { echo 'Baseline de upgrade nao contem exatamente as tres versoes historicas.' >&2; exit 1; }
upgrade_sql "INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Usuario Upgrade', 'upgrade-fixture', 'upgrade-fixture@example.invalid', 'sintetico', '[]');"
upgrade_console doctrine:migrations:migrate
upgrade_console doctrine:schema:validate
upgrade_sql 'SELECT version FROM doctrine_migration_versions' | LC_ALL=C sort |
  cmp -s "$directory/fixture-versions" - || { echo 'Upgrade nao instalou o conjunto exato de migrations da imagem.' >&2; exit 1; }
[[ $(upgrade_sql "SELECT count(*) FROM core_user WHERE username = 'upgrade-fixture'") == 1 ]] || { echo 'Upgrade perdeu dado sintetico do baseline.' >&2; exit 1; }
docker exec "$(compose ps -q db)" dropdb -U veredas "$upgrade_db"
echo 'Upgrade direcionado das tres migrations historicas para a imagem candidata: PASS.'
printf 'image=%s\ndb_volume=%s\nchecklist_volume=%s\nrelease=%s\nledger_sha256=%s\n' "$candidate_id" "$db_volume" "$files_volume" "$release1" "$(sha256sum "$state/migrations-ledger" | awk '{print $1}')" > "$state/current"
chmod 600 "$state/migrations-ledger" "$state/current"
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
assert_sentinel_preserved
! grep -q '^manager_image=' "$state/current" || { echo 'Fixture deveria representar current legado sem Gestor.' >&2; exit 1; }
publish "$release2" "$normal_id"
grep -q "image=$normal_id" "$state/current"
grep -Fxq "manager_image=$manager2_id" "$state/current" || { echo 'Primeira adocao nao consolidou o Gestor em current.' >&2; exit 1; }
grep -Fxq "PWA_GESTOR_IMAGE=$manager2_id" "$install/homologacao.env" || { echo 'Gestor nao foi persistido no ambiente.' >&2; exit 1; }
[[ $(docker inspect --format '{{.Image}}' "$(docker compose --project-name "$pwa_project" --env-file "$install/homologacao.env" -f "$directory/pwa/compose.yaml" ps -q gestor)") == "$manager2_id" ]] || { echo 'Container do Gestor diverge da imagem consolidada.' >&2; exit 1; }
manager_body=$(curl -fsS "$origin/canais/gestor/") || { echo 'Rota do Gestor nao respondeu.' >&2; exit 1; }
grep -Fq 'data-portal="manager"' <<< "$manager_body" || { echo 'Rota do Gestor nao apresentou o marcador esperado.' >&2; exit 1; }
grep -Fq '"status":"success"' "$directory/receipt-$release2.json"
grep -Fq '"deployment_contract_version":4' "$directory/receipt-$release2.json"
grep -Fq '"release":"'$release2'"' "$directory/receipt-$release2.json"
grep -Fq '"db_volume":"'$db_volume'"' "$directory/receipt-$release2.json"
grep -Fq '"checklist_volume":"'$files_volume'"' "$directory/receipt-$release2.json"
grep -Fq '"gateway_result":"success"' "$directory/receipt-$release2.json"
grep -Fq '"pwa_result":"manager-deployed"' "$directory/receipt-$release2.json"
grep -Fq '"manager_image_id":"'$manager2_id'"' "$directory/receipt-$release2.json"
grep -Fq '"gestor":{"state":"deployed","image_id":"'$manager2_id'"}' "$directory/receipt-$release2.json"
assert_fixture_migrations
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
status=0; publish "$release3" "$bad_id" || status=$?
[[ $status != 0 ]] || { echo 'Publicacao ruim deveria falhar.' >&2; exit 1; }
grep -q "image=$normal_id" "$state/current"
grep -Fxq "manager_image=$manager2_id" "$state/current" || { echo 'Falha na simulacao alterou o Gestor consolidado.' >&2; exit 1; }
grep -Fxq "PWA_GESTOR_IMAGE=$manager2_id" "$install/homologacao.env" || { echo 'Falha na simulacao alterou o Gestor persistido.' >&2; exit 1; }
assert_fixture_migrations
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
# A candidata fisica e valida no clone; para exercitar a recuperacao fisica,
# a falha precisa ocorrer depois da migracao ativa. Injeta-se a falha apenas
# na copia instalada das operacoes, na etapa ativar, sem alterar o script real.
sed -i "s/^ativar)$/ativar)\n    [[ \$release != $release4 ]] || fail 'Falha injetada na ativacao (teste de recuperacao fisica).'/" "$install/operacoes-homologacao.sh"
grep -q 'Falha injetada na ativacao' "$install/operacoes-homologacao.sh"
status=0; publish "$release4" "$physical_id" || status=$?
[[ $status != 0 ]] || { echo 'Publicacao fisica deveria falhar.' >&2; exit 1; }
grep -q "image=$normal_id" "$state/current"
grep -Fxq "manager_image=$manager2_id" "$state/current" || { echo 'Recuperacao fisica nao preservou o Gestor anterior.' >&2; exit 1; }
grep -Fxq "PWA_GESTOR_IMAGE=$manager2_id" "$install/homologacao.env" || { echo 'Recuperacao fisica nao preservou o Gestor persistido.' >&2; exit 1; }
new_db=$(grep '^db_volume=' "$state/current" | cut -d= -f2-)
new_files=$(grep '^checklist_volume=' "$state/current" | cut -d= -f2-)
[[ $new_db != "$db_volume" ]] || { echo 'Recuperacao fisica nao trocou o volume.' >&2; exit 1; }
export HOMOLOGACAO_DB_VOLUME=$new_db
export HOMOLOGACAO_CHECKLIST_VOLUME=$new_files
db_volume=$new_db
files_volume=$new_files
assert_fixture_migrations
[[ $(db_count "SELECT to_regclass('public.publicacao_probe') IS NOT NULL") == f ]] || { echo 'Tabela da candidata permaneceu apos recuperacao.' >&2; exit 1; }
[[ $(db_count "SELECT count(*) FROM core_user WHERE username = 'teste-publicacao'") == 1 ]] || { echo 'Recuperacao fisica perdeu dados.' >&2; exit 1; }
[[ $(docker exec "$(compose ps -q core-web)" cat /app/var/private/driver-checklists/prova.txt) == antes ]] || { echo 'Recuperacao fisica perdeu checklist.' >&2; exit 1; }
[[ $(db_count 'SELECT max(id) FROM core_user') == "$initial_user_id" ]] || { echo 'Recuperacao fisica alterou o maior ID de core_user.' >&2; exit 1; }
[[ $(db_count "SELECT last_value || ':' || is_called FROM public.core_user_id_seq") == "$initial_sequence_state" ]] || { echo 'Recuperacao fisica nao preservou o estado da sequencia de core_user.' >&2; exit 1; }
[[ $(db_count "SELECT string_agg(c.relname, ',' ORDER BY c.relname) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'S'") == "$initial_sequence_inventory" ]] || { echo 'Recuperacao fisica alterou o inventario de sequencias PostgreSQL.' >&2; exit 1; }
assert_sentinel_preserved
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
grep -Fxq "HOMOLOGACAO_DB_VOLUME=$new_db" "$install/homologacao.env" || { echo 'Recuperacao fisica nao sincronizou o volume do banco no ambiente.' >&2; exit 1; }
grep -Fxq "HOMOLOGACAO_CHECKLIST_VOLUME=$new_files" "$install/homologacao.env" || { echo 'Recuperacao fisica nao sincronizou o volume de checklists no ambiente.' >&2; exit 1; }
[[ $(grep -c '^HOMOLOGACAO_DB_VOLUME=' "$install/homologacao.env") == 1 ]] || { echo 'Volume do banco duplicado no ambiente apos recuperacao.' >&2; exit 1; }
[[ $(grep -c '^HOMOLOGACAO_CHECKLIST_VOLUME=' "$install/homologacao.env") == 1 ]] || { echo 'Volume de checklists duplicado no ambiente apos recuperacao.' >&2; exit 1; }
publish "$release2" "$normal_id"
grep -q "image=$normal_id" "$state/current"
grep -Fxq "manager_image=$manager2_id" "$state/current" || { echo 'Reexecucao nao preservou o Gestor consolidado.' >&2; exit 1; }
grep -Fxq "PWA_GESTOR_IMAGE=$manager2_id" "$install/homologacao.env" || { echo 'Reexecucao nao preservou o Gestor persistido.' >&2; exit 1; }
grep -Fq '"manager_image_id":"'$manager2_id'"' "$directory/receipt-$release2.json"
[[ $(grep '^db_volume=' "$state/current" | cut -d= -f2-) == "$new_db" ]] || { echo 'Publicacao subsequente trocou o volume recuperado do banco.' >&2; exit 1; }
[[ $(grep '^checklist_volume=' "$state/current" | cut -d= -f2-) == "$new_files" ]] || { echo 'Publicacao subsequente trocou o volume recuperado de checklists.' >&2; exit 1; }
grep -Fq '"db_volume":"'$new_db'"' "$directory/receipt-$release2.json"
grep -Fq '"checklist_volume":"'$new_files'"' "$directory/receipt-$release2.json"
assert_fixture_migrations
[[ $(db_count "SELECT count(*) FROM core_user WHERE username = 'teste-publicacao'") == 1 ]] || { echo 'Publicacao subsequente perdeu dados.' >&2; exit 1; }
[[ $(docker exec "$(compose ps -q core-web)" cat /app/var/private/driver-checklists/prova.txt) == antes ]] || { echo 'Publicacao subsequente perdeu checklist.' >&2; exit 1; }
# Segunda publicacao bem-sucedida consecutiva: Core e Gestor mudam para IDs
# distintos dos consolidados na reexecucao imediatamente anterior.
publish "$release5" "$subsequent_id"
grep -Fxq "image=$subsequent_id" "$state/current" || { echo 'Publicacao consecutiva nao consolidou o Core distinto.' >&2; exit 1; }
grep -Fxq "manager_image=$manager5_id" "$state/current" || { echo 'Publicacao consecutiva nao consolidou o Gestor distinto.' >&2; exit 1; }
grep -Fxq "PWA_GESTOR_IMAGE=$manager5_id" "$install/homologacao.env" || { echo 'Publicacao consecutiva nao persistiu o Gestor distinto.' >&2; exit 1; }
[[ $(docker inspect --format '{{.Image}}' "$(docker compose --project-name "$pwa_project" --env-file "$install/homologacao.env" -f "$directory/pwa/compose.yaml" ps -q gestor)") == "$manager5_id" ]] || { echo 'Container do Gestor diverge apos publicacao consecutiva.' >&2; exit 1; }
manager_body=$(curl -fsS "$origin/canais/gestor/") || { echo 'Rota do Gestor nao respondeu apos publicacao consecutiva.' >&2; exit 1; }
grep -Fq 'data-portal="manager"' <<< "$manager_body" || { echo 'Marcador do Gestor ausente apos publicacao consecutiva.' >&2; exit 1; }
grep -Fq 'gestor-candidato-5' <<< "$manager_body" || { echo 'Conteudo do Gestor distinto nao foi servido.' >&2; exit 1; }
grep -Fq '"release":"'$release5'"' "$directory/receipt-$release5.json"
grep -Fq '"manager_image_id":"'$manager5_id'"' "$directory/receipt-$release5.json"
grep -Fq '"gestor":{"state":"deployed","image_id":"'$manager5_id'"}' "$directory/receipt-$release5.json"
[[ $(grep '^db_volume=' "$state/current" | cut -d= -f2-) == "$new_db" ]] || { echo 'Publicacao consecutiva trocou o volume recuperado do banco.' >&2; exit 1; }
[[ $(grep '^checklist_volume=' "$state/current" | cut -d= -f2-) == "$new_files" ]] || { echo 'Publicacao consecutiva trocou o volume recuperado de checklists.' >&2; exit 1; }
assert_fixture_migrations
[[ $(db_count "SELECT last_value || ':' || is_called FROM public.core_user_id_seq") == "$initial_sequence_state" ]] || { echo 'Publicacao subsequente nao preservou o estado da sequencia de core_user.' >&2; exit 1; }
[[ $(db_count "SELECT string_agg(c.relname, ',' ORDER BY c.relname) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'S'") == "$initial_sequence_inventory" ]] || { echo 'Publicacao subsequente alterou o inventario de sequencias PostgreSQL.' >&2; exit 1; }
next_user_id=$(db_count "WITH inserted AS (INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Usuario Sequencia', 'teste-sequencia', 'sequencia@example.invalid', 'sintetico', '[]') RETURNING id) SELECT id FROM inserted")
if ! [[ $next_user_id =~ ^[0-9]+$ ]]; then echo 'Insercao apos recuperacao nao retornou ID numerico.' >&2; exit 1; fi
if (( next_user_id <= initial_user_id )); then echo 'Sequencia PostgreSQL nao avancou sem colisao apos recuperacao.' >&2; exit 1; fi
[[ $(db_count "SELECT count(*) FROM core_user WHERE username IN ('teste-publicacao', 'teste-sequencia')") == 2 ]] || { echo 'Usuarios da prova de sequencia nao foram preservados.' >&2; exit 1; }
assert_sentinel_preserved
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
echo 'Teste ponta a ponta descartavel: banco novo, publicacao normal, falha, recuperacao fisica, publicacao subsequente, volume historico e sequencias PostgreSQL verificados.'
