FROM ubuntu/apache2:latest

RUN apt-get update && apt-get install -y \
    curl \
    dnsutils \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

#COPY S D
COPY index.html .
COPY entrypoint.sh /

RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
#CMD ["apache2ctl","-D","FOREGROUND"]
