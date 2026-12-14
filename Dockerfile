FROM php:8.2-apache-trixie AS base
# see https://github.com/mlocati/docker-php-extension-installer#downloading-the-script-on-the-fly
ADD https://github.com/mlocati/docker-php-extension-installer/releases/latest/download/install-php-extensions /usr/local/bin/
RUN apt-get update &&\
    apt-get install -y --no-install-recommends git zip mariadb-client vim lftp libapache2-mod-evasive nodejs npm grunt&&\
    echo 'syntax on\nfiletype plugin indent on\nset tabstop=4\nset shiftwidth=4\nset expandtab' > /root/.vimrc &&\
    ### PHP config \
    chmod +x /usr/local/bin/install-php-extensions &&\
    sync &&\
    install-php-extensions gd intl ldap mysqli pdo_mysql soap xml xsl zip @composer-2 &&\
    cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini"
COPY local /var/www/local
COPY start.sh /var/www/start.sh
COPY scripts/install-aksearch.sh scripts/aksearch-sources.txt /tmp/
COPY scripts/configure-vufind-database.php /tmp/configure-vufind-database.php
RUN a2enmod rewrite &&\
    a2enmod remoteip &&\
    sh /tmp/install-aksearch.sh /usr/local/vufind /tmp/aksearch-sources.txt &&\
    ### Apache \
    chown -R www-data:www-data /var/www /usr/local/vufind &&\
    ln -s /var/www/local/config/vufind/httpd-vufind.conf /etc/apache2/conf-enabled/vufind.conf &&\
    ln -s /usr/local/vufind /var/www/vufind
COPY composer.json composer.lock /usr/local/vufind/
# After cloning of the vufind/aksearch repo in /usr/local/vufind/harvest
COPY harvest/* /usr/local/vufind/harvest/
### VuFind config tuning which can be done as a www-data user
USER www-data
RUN cd /usr/local/vufind &&\
    composer install --no-interaction --no-scripts -o --no-dev &&\
    # setup swaggerui \
    vendor/bin/phing installswaggerui &&\
    mkdir /var/www/cache
USER root
RUN sed -i 's#DocumentRoot /var/www/html#DocumentRoot /usr/local/vufind/public#' /etc/apache2/sites-available/000-default.conf
WORKDIR /usr/local/vufind
CMD ["/var/www/start.sh"]
ENV VUFIND_HOME=/usr/local/vufind VUFIND_LOCAL_DIR=/var/www/local VUFIND_CACHE_DIR=/var/www/cache VUFIND_LOCAL_MODULES=AkSearch,AkSearchApi,AkSearchConsole,AkSearchSearch,aksearchExt

FROM base AS deploy
ARG THEME_COMMIT
ARG EXTEND_COMMIT
RUN rm -rf vendor/acdh-oeaw/ak-search-acdh-theme vendor/acdh-oeaw/aksearch-ext
COPY --from=theme --chown=www-data:www-data / vendor/acdh-oeaw/ak-search-acdh-theme/
COPY --from=extend --chown=www-data:www-data / vendor/acdh-oeaw/aksearch-ext/
USER www-data
RUN composer dump-autoload --no-dev --no-scripts --optimize --no-interaction
USER root
LABEL org.aksearch.theme-commit=$THEME_COMMIT org.aksearch.extend-commit=$EXTEND_COMMIT

FROM base AS default
