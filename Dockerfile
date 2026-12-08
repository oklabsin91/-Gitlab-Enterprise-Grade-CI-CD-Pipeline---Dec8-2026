FROM ubuntu/apache2:latest

RUN apt update -y && apt upgrade -y && apt install vim curl tree certbot -y

WORKDIR /var/www/html

COPY index.html .

COPY entrypoint.sh /

RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
