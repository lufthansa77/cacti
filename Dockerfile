FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    mariadb-client \
    rrdtool \
    cron \
    snmp \
    snmpd \
    wget \
    gnupg \
    lsb-release \
    mc \
    zip \
    unzip \
    telnet \
    git \
    iputils-ping \
    rsync \
    vim

RUN apt-get update && \
    apt-get install -y \
    apache2 \
    php \
    php-ldap \
    php-gd \
    php-xml \
    php-zip \
    php-mbstring \
    php-gmp \
    php-snmp \
    php-cli \
    php-common \
    php-mysql \
    php-mysqli \
    php-pdo \
    php-pdo-mysql \
    php-intl \
    php-sockets \
    php-snmp \
    php-posix \
    php-xml \
    php-json \
    php-curl \
    curl 

#    apt-get clean && \
#    rm -rf /var/lib/apt/lists/*


WORKDIR /var/www/html


ENV TZ=Europe/Prague
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

RUN rm -f /var/www/html/index.html

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV HOME=${DATA_DIR}

ENTRYPOINT ["/entrypoint.sh"]

EXPOSE 80


