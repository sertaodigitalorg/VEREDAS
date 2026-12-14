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
sentinel=
state="$install/publicacao-state"
cleanup() {
  local result=$? volume
  if [[ -d $install ]]; then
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
  docker image rm "veredas-core-homologacao:$release1" "veredas-core-homologacao:$release2" "veredas-core-homologacao:$release3" "veredas-core-homologacao:$release4" "veredas-test-core:$project-anterior" "veredas-test-core:$project-baseline-versao" "veredas-test-core:$project-baseline-hash" > /dev/null 2>&1 || true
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
    sed -i 's/\r$//' "$ctx/app/migrations/Version20261211115830.php"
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
compose() { docker compose --project-name "$project" --env-file "$install/homologacao.env" -f "$install/compose.yaml" -f "$install/compose.gateway.yaml" "$@"; }
wait_url() { local url=$1 code=; for _ in $(seq 1 60); do code=$(curl -s -o /dev/null -w '%{http_code}' "$url" || true); [[ $code == 200 ]] && return 0; sleep 2; done; echo "Sem resposta 200 em $url" >&2; return 1; }
db_count() { docker exec "$(compose ps -q db)" psql -X -w -U veredas -d veredas -tAc "$1"; }
publish() { local release=$1 image_id=$2; { printf '%s %s\n' "$release" "$image_id"; docker save "veredas-core-homologacao:$release"; } | bash "$install/publicar-homologacao.sh"; }
adopt() { bash "$install/adotar-baseline-homologacao.sh" "$release1" "$1" ADOTAR-BASELINE; }
assert_invalid_baseline() {
  local mode=$1 change=$2 expected=$3 tag="veredas-test-core:$project-baseline-$1"
  printf 'FROM veredas-core-homologacao:%s\nRUN %s\n' "$release1" "$change" |
    docker build --pull=false -q -t "$tag" - > /dev/null
  if adopt "$(docker image inspect --format '{{.Id}}' "$tag")" > "$directory/baseline-$mode.log" 2>&1; then
    echo 'Adoção aceitou baseline não revisado.' >&2
    exit 1
  fi
  grep -Fq "$expected" "$directory/baseline-$mode.log"
  [[ $(db_count "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL") == f ]]
  [[ -f $install/gateway-state/open && ! -e $state/active ]]
}
cp -a "$root/deploy/core/." "$install/"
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
POSTGRES_PASSWORD=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
APP_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
ENV
printf 'PUBLIC_ORIGIN=%s\nCORE_HTTP_PORT=%s\n' "$origin" "$port" >> "$install/homologacao.env"
chmod 600 "$install/homologacao.env"
printf 'PROJECT_NAME=%s\nENV_FILE=homologacao.env\nGATEWAY_STATE_DIR=gateway-state\nREVERSIBLE_FILE=migracoes-reversiveis.txt\n' "$project" > "$install/homologacao-operacoes.conf"
: > "$install/migracoes-reversiveis.txt"
chmod 600 "$install/migracoes-reversiveis.txt"
docker volume create "$db_volume" > /dev/null
docker volume create "$files_volume" > /dev/null
sentinel=$(docker volume create "veredas-homologacao-db-recovery-$project")
export HOMOLOGACAO_DB_VOLUME=$db_volume
export HOMOLOGACAO_CHECKLIST_VOLUME=$files_volume
candidate_id=$(build_image "veredas-core-homologacao:$release1" candidato)
previous_id=$(build_image "veredas-test-core:$project-anterior" anterior)
normal_id=$(build_image "veredas-core-homologacao:$release2" normal)
bad_id=$(build_image "veredas-core-homologacao:$release3" ruim)
physical_id=$(build_image "veredas-core-homologacao:$release4" fisico)
export CORE_IMAGE=$previous_id
compose up -d --wait --wait-timeout 120 db
compose run --rm --no-deps --user www-data -T core-web php bin/console doctrine:schema:create --no-interaction
compose up -d --wait --wait-timeout 150 --no-deps core-web gateway
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
docker exec "$(compose ps -q core-web)" sh -c 'printf antes > /app/var/private/driver-checklists/prova.txt'
docker exec "$(compose ps -q db)" psql -X -w -U veredas -d veredas -v ON_ERROR_STOP=1 -c "INSERT INTO core_user (is_active, created_at, updated_at, full_name, username, email, password, roles) VALUES (true, now(), now(), 'Usuario Teste', 'teste-publicacao', 'teste@example.invalid', 'sintetico', '[]');"
assert_invalid_baseline versao \
  'mv /app/migrations/Version20261211115830.php /app/migrations/Version20261211115831.php' \
  'Adoção exige somente a versão revisada do baseline.'
assert_invalid_baseline hash \
  'echo >> /app/migrations/Version20261211115830.php' \
  'SHA-256 do baseline difere do arquivo versionado e revisado.'

# Falha após criar a tabela e antes de registrar a versão, apenas na etapa ativa.
sed -i '/^    console_active .* doctrine:migrations:sync-metadata-storage$/a\    fail "Falha injetada após criar metadados."' "$install/operacoes-homologacao.sh"
if adopt "$candidate_id" > "$directory/adocao-interrompida.log" 2>&1; then
  echo 'Adoção com falha injetada deveria falhar.' >&2
  exit 1
fi
grep -Fq 'Falha injetada após criar metadados.' "$directory/adocao-interrompida.log"
grep -Fq 'Banco e arquivos restaurados em volumes novos' "$directory/adocao-interrompida.log"
new_db=$(sed -n 's/^db_volume=//p' "$state/current")
new_files=$(sed -n 's/^checklist_volume=//p' "$state/current")
[[ $new_db == "$project"-db-recovery-* && $new_db != "$db_volume" ]]
[[ $new_files == "$project"-checklists-recovery-* && $new_files != "$files_volume" ]]
db_volume=$new_db
files_volume=$new_files
export HOMOLOGACAO_DB_VOLUME=$db_volume HOMOLOGACAO_CHECKLIST_VOLUME=$files_volume
[[ $(db_count "SELECT to_regclass('public.doctrine_migration_versions') IS NOT NULL") == f ]]
[[ $(db_count "SELECT count(*) FROM core_user WHERE username = 'teste-publicacao'") == 1 ]]
[[ $(docker exec "$(compose ps -q core-web)" cat /app/var/private/driver-checklists/prova.txt) == antes ]]
wait_url "$origin/health"
cp "$root/deploy/core/operacoes-homologacao.sh" "$install/operacoes-homologacao.sh"
adopt "$candidate_id"
[[ $(db_count 'SELECT count(*) FROM doctrine_migration_versions') == 1 ]] || { echo 'Adocao nao registrou baseline.' >&2; exit 1; }
[[ $(db_count "SELECT count(*) FROM core_user WHERE username = 'teste-publicacao'") == 1 ]] || { echo 'Adocao alterou dados.' >&2; exit 1; }
[[ $(wc -l < "$state/migrations-ledger") == 1 ]] || { echo 'Ledger da adocao invalido.' >&2; exit 1; }
grep -q Version20261211115830 "$state/migrations-ledger"
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
publish "$release2" "$normal_id"
grep -q "image=$normal_id" "$state/current"
[[ $(db_count 'SELECT count(*) FROM doctrine_migration_versions') == 1 ]] || { echo 'Publicacao normal alterou migracoes.' >&2; exit 1; }
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
status=0; publish "$release3" "$bad_id" || status=$?
[[ $status != 0 ]] || { echo 'Publicacao ruim deveria falhar.' >&2; exit 1; }
grep -q "image=$normal_id" "$state/current"
[[ $(db_count 'SELECT count(*) FROM doctrine_migration_versions') == 1 ]] || { echo 'Falha na simulacao alterou migracoes.' >&2; exit 1; }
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
new_db=$(grep '^db_volume=' "$state/current" | cut -d= -f2-)
new_files=$(grep '^checklist_volume=' "$state/current" | cut -d= -f2-)
[[ $new_db != "$db_volume" ]] || { echo 'Recuperacao fisica nao trocou o volume.' >&2; exit 1; }
export HOMOLOGACAO_DB_VOLUME=$new_db
export HOMOLOGACAO_CHECKLIST_VOLUME=$new_files
db_volume=$new_db
files_volume=$new_files
[[ $(db_count 'SELECT count(*) FROM doctrine_migration_versions') == 1 ]] || { echo 'Recuperacao fisica alterou migracoes.' >&2; exit 1; }
[[ $(db_count "SELECT to_regclass('public.publicacao_probe') IS NOT NULL") == f ]] || { echo 'Tabela da candidata permaneceu apos recuperacao.' >&2; exit 1; }
[[ $(db_count "SELECT count(*) FROM core_user WHERE username = 'teste-publicacao'") == 1 ]] || { echo 'Recuperacao fisica perdeu dados.' >&2; exit 1; }
[[ $(docker exec "$(compose ps -q core-web)" cat /app/var/private/driver-checklists/prova.txt) == antes ]] || { echo 'Recuperacao fisica perdeu checklist.' >&2; exit 1; }
wait_url "$origin/health"
wait_url "$origin/pt_BR/login"
echo 'Teste ponta a ponta descartavel: adocao, publicacao normal, falha e recuperacao fisica verificados.'
