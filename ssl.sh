#!/bin/bash
set -e
source /opt/cac/.env

echo "🔒 Installation SSL pour ${DOMAIN}..."
read -p "Email pour Let's Encrypt: " EMAIL

docker compose run --rm certbot certonly \
  --webroot --webroot-path=/var/lib/letsencrypt \
  -d ${DOMAIN} -d www.${DOMAIN} -d admin.${DOMAIN} \
  --email ${EMAIL} --agree-tos --non-interactive

# Réécrire nginx avec SSL
cat > /opt/cac/nginx/default.conf <<EOF
server {
    listen 80;
    server_name ${DOMAIN} www.${DOMAIN};
    location /.well-known/acme-challenge/ { root /var/lib/letsencrypt; }
    location / { return 301 https://\$host\$request_uri; }
}
server {
    listen 443 ssl;
    server_name ${DOMAIN} www.${DOMAIN};
    ssl_certificate /etc/letsencrypt/live/${DOMAIN}/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/${DOMAIN}/privkey.pem;
    client_max_body_size 10M;
    location / { proxy_pass http://frontend:80; proxy_set_header Host \$host; proxy_set_header X-Real-IP \$remote_addr; proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for; proxy_set_header X-Forwarded-Proto \$scheme; }
    location /api/ { proxy_pass http://backend:8080; proxy_set_header Host \$host; proxy_set_header X-Real-IP \$remote_addr; proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for; proxy_set_header X-Forwarded-Proto \$scheme; }
    location /uploads/ { proxy_pass http://backend:8080; proxy_set_header Host \$host; expires 30d; }
}
EOF

cat > /opt/cac/nginx/admin.conf <<EOF
server {
    listen 80;
    server_name admin.${DOMAIN};
    location /.well-known/acme-challenge/ { root /var/lib/letsencrypt; }
    location / { return 301 https://\$host\$request_uri; }
}
server {
    listen 443 ssl;
    server_name admin.${DOMAIN};
    ssl_certificate /etc/letsencrypt/live/${DOMAIN}/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/${DOMAIN}/privkey.pem;
    client_max_body_size 10M;
    location / { proxy_pass http://admin:80; proxy_set_header Host \$host; proxy_set_header X-Real-IP \$remote_addr; proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for; proxy_set_header X-Forwarded-Proto \$scheme; }
    location /api/ { proxy_pass http://backend:8080; proxy_set_header Host \$host; proxy_set_header X-Real-IP \$remote_addr; proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for; proxy_set_header X-Forwarded-Proto \$scheme; }
    location /uploads/ { proxy_pass http://backend:8080; proxy_set_header Host \$host; }
}
EOF

docker compose restart nginx
echo "✅ SSL activé : https://${DOMAIN} + https://admin.${DOMAIN}"
