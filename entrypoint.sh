#!/bin/bash

set -e

APP_ENV="${APP_ENV:-development}"
FQDN="${FQDN:-localhost}"

CERT_DIR="/etc/letsencrypt/live/${FQDN}"
FULLCHAIN="${CERT_DIR}/fullchain.pem"
PRIVKEY="${CERT_DIR}/privkey.pem"

echo "======================================"
echo " Application: ${NAME:-unknown}"
echo " Environment: ${APP_ENV}"
echo " Domain:      ${FQDN}"
echo "======================================"

SSL_ENABLED=false

# 1. Development environment: HTTP only
if [ "$APP_ENV" = "development" ]; then

    echo "[INFO] Development environment detected."
    echo "[INFO] SSL disabled."

else

    echo "[INFO] Checking Let's Encrypt certificate..."

    # 2. Check whether certificate files exist
    if [ -f "$FULLCHAIN" ] && [ -f "$PRIVKEY" ]; then

        echo "[INFO] Certificate files found."

        # 3. Check certificate expiration and domain
        if openssl x509 -in "$FULLCHAIN" \
            -noout -checkend 0 \
            -checkhost "$FQDN" >/dev/null 2>&1; then

            echo "[SUCCESS] Certificate is valid and not expired."
            SSL_ENABLED=true

        else
            echo "[WARNING] Certificate expired or domain mismatch."
        fi

    else
        echo "[WARNING] SSL certificate not found."
    fi

fi

# Configure Apache SSL if certificate is valid
if [ "$SSL_ENABLED" = true ]; then

    echo "[INFO] Enabling Apache SSL..."

    a2enmod ssl

    cat > /etc/apache2/sites-available/000-default-ssl.conf <<EOF
<VirtualHost *:443>

    ServerName ${FQDN}

    DocumentRoot /var/www/html

    SSLEngine on

    SSLCertificateFile ${FULLCHAIN}
    SSLCertificateKeyFile ${PRIVKEY}

    <Directory /var/www/html>
        Options FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/ssl-error.log
    CustomLog \${APACHE_LOG_DIR}/ssl-access.log combined

</VirtualHost>
EOF

    a2ensite 000-default-ssl.conf

    echo "[SUCCESS] HTTPS configured."

else

    echo "[INFO] Starting Apache using HTTP only."

fi

# Validate Apache configuration
apache2ctl configtest

echo "[INFO] Starting Apache..."

exec apache2ctl -D FOREGROUND

