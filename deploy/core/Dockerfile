FROM php:8.4-apache-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends git unzip libicu-dev libpq-dev libsqlite3-dev libzip-dev \
    && docker-php-ext-install intl pdo_pgsql pdo_sqlite zip opcache \
    && rm -rf /var/lib/apt/lists/* \
    && a2enmod rewrite

COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
COPY deploy/core/apache.conf /etc/apache2/sites-available/000-default.conf

WORKDIR /app
COPY VEREDAS-Core/apps/core-web/ ./

# Apache workers need read access even when the source was checked out with a restrictive umask.
RUN chmod -R a+rX,go-w /app

# The existing admin command uses Stopwatch, which the Core lock file lists as a dev dependency.
RUN test ! -e .env && test ! -e .git && test ! -e data \
    && test ! -d tests && test ! -f src/DataFixtures/AppFixtures.php \
    && COMPOSER_ALLOW_SUPERUSER=1 composer install --no-interaction --prefer-dist --no-scripts --optimize-autoloader \
    && (for attempt in 1 2 3; do APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console importmap:install && break; [ "$attempt" -lt 3 ] || exit 1; sleep $((attempt * 3)); done) \
    && APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console sass:build \
    && APP_ENV=prod APP_DEBUG=0 APP_SECRET=build-only php bin/console asset-map:compile \
    && rm -rf var/cache \
    && mkdir -p var/private/driver-checklists \
    && chown -R www-data:www-data var

RUN cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && printf 'variables_order=EGPCS\nexpose_php=Off\n' > "$PHP_INI_DIR/conf.d/veredas.ini"
