#!/bin/bash

set -e

APP_ENV="${APP_ENV:-development}"
FQDN="${FQDN:-localhost}"
LETSENCRYPT_EMAIL="${LETSENCRYPT_EMAIL:-}"

CERT_DIR="/etc/letsencrypt/live/${FQDN}"
FULLCHAIN="${CERT_DIR}/fullchain.pem"
PRIVKEY="${CERT_DIR}/privkey.pem"

SSL_ENABLED=false

echo "======================================"
echo " Application: ${NAME:-unknown}"
echo " Environment: ${APP_ENV}"
echo " Domain:      ${FQDN}"
echo "======================================"

# Development: HTTP only
if [ "$APP_ENV" = "development" ]; then

    echo "[INFO] Development mode. SSL disabled."

else

    echo "[INFO] Checking SSL certificate..."

    # Check existing certificate
    if [ -f "$FULLCHAIN" ] && [ -f "$PRIVKEY" ] &&
       openssl x509 -in "$FULLCHAIN" -noout \
         -checkend 0 -checkhost "$FQDN" >/dev/null 2>&1; then

        echo "[SUCCESS] Existing SSL certificate is valid."
        SSL_ENABLED=true

    else

        echo "[WARNING] Certificate missing, expired or invalid."

        # Validate required configuration
        if [ -z "$LETSENCRYPT_EMAIL" ] || [ "$FQDN" = "localhost" ]; then
            echo "[ERROR] Valid FQDN and LETSENCRYPT_EMAIL are required."
        else

            echo "[INFO] Requesting Let's Encrypt certificate..."

            # Certbot standalone requires public port 80
            if certbot certonly \
                --standalone \
                --preferred-challenges http \
                --cert-name "$FQDN" \
                -d "$FQDN" \
                --email "$LETSENCRYPT_EMAIL" \
                --agree-tos \
                --non-interactive; then

                echo "[SUCCESS] Certificate issued successfully."

                if openssl x509 -in "$FULLCHAIN" -noout \
                    -checkend 0 -checkhost "$FQDN" >/dev/null 2>&1; then
                    SSL_ENABLED=true
                fi

            else
                echo "[ERROR] Certbot certificate request failed."
            fi

        fi
    fi
fi

# Configure Apache global ServerName
echo "ServerName ${FQDN}" > /etc/apache2/conf-available/servername.conf
a2enconf servername >/dev/null

# Configure HTTPS
if [ "$SSL_ENABLED" = true ]; then

    echo "[INFO] Enabling Apache SSL..."

    a2enmod ssl >/dev/null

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

    a2ensite 000-default-ssl.conf >/dev/null

    echo "[SUCCESS] HTTPS enabled."

else
    echo "[WARNING] SSL unavailable. Continuing with HTTP."
fi

apache2ctl configtest

echo "[INFO] Starting Apache..."

exec apache2ctl -D FOREGROUND

