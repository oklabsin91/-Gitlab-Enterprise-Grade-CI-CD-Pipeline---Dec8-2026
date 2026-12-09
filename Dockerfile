FROM ubuntu/apache2:latest

RUN apt-get update && apt-get install -y \
    curl \
    dnsutils \
    ca-certificates \
    certbot \
    python3-certbot-apache \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

# Copy website files
COPY index.html .

# Copy entrypoint script
COPY entrypoint.sh /

RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]

# CMD ["apache2ctl", "-D", "FOREGROUND"]

