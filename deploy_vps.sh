#!/bin/bash
set -euo pipefail

# Deploy VarnaiFarmFresh public website to Ubuntu VPS for varnai.tech and varnai.in
STAMP=$(date +%Y%m%d_%H%M%S)
TAR_FILE="${1:-/root/varnai-farm-fresh.tar.gz}"
WEB_ROOT="/var/www/varnai-farm-fresh"

if [ -f "$TAR_FILE" ]; then
    echo "=== 1. Extracting VarnaiFarmFresh (atomic symlink swap) ==="
    RELEASE_DIR="/var/www/releases/farm_fresh_${STAMP}"
    mkdir -p "$RELEASE_DIR"
    tar -xzf "$TAR_FILE" -C "$RELEASE_DIR"
    ln -sfn "$RELEASE_DIR" "$WEB_ROOT"
    ls -dt /var/www/releases/farm_fresh_* 2>/dev/null | tail -n +4 | xargs -r rm -rf
else
    echo "ERROR: Bundle not found at $TAR_FILE"
    exit 1
fi

echo "=== 2. Configuring Nginx for varnai.tech and varnai.in ==="
cat > /etc/nginx/sites-available/varnai-farm-fresh <<'NGINX'
server {
    listen 80;
    server_name varnai.tech www.varnai.tech varnai.in www.varnai.in;

    root /var/www/varnai-farm-fresh;
    index index.html;

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml application/xml;

    location ~* \.(html|xml|txt)$ {
        add_header Cache-Control "no-cache, no-store, must-revalidate" always;
        try_files $uri $uri/ =404;
    }

    location ~* \.(css|js|png|jpg|jpeg|webp|svg|ico)$ {
        expires 30d;
        add_header Cache-Control "public, immutable" always;
        try_files $uri =404;
    }

    location / {
        try_files $uri $uri/ /index.html;
    }
}
NGINX

ln -sf /etc/nginx/sites-available/varnai-farm-fresh /etc/nginx/sites-enabled/varnai-farm-fresh
nginx -t
systemctl reload nginx

if command -v ufw >/dev/null 2>&1; then
    ufw allow 80/tcp || true
    ufw allow 443/tcp || true
fi

echo "=== 3. Issuing/Updating HTTPS SSL certificates via Certbot ==="
if ! command -v certbot >/dev/null 2>&1; then
    apt-get update -y
    apt-get install -y certbot python3-certbot-nginx
fi

certbot --nginx -d varnai.tech -d www.varnai.tech -d varnai.in -d www.varnai.in \
    --non-interactive --agree-tos --register-unsafely-without-email --redirect || true
systemctl reload nginx

echo "=== 4. Verifying local Nginx response ==="
curl -fsSI -H "Host: varnai.tech" http://127.0.0.1/ | head -n 5
curl -fsSI -H "Host: varnai.in" http://127.0.0.1/ | head -n 5
echo "=== DONE: https://varnai.tech and https://varnai.in are live! ==="
