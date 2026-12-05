#!/bin/bash
set -euo pipefail

# Deploy VarnaiFarmFresh public website to Ubuntu VPS on dedicated port 8085 (+ varnai.tech / varnai.in)
STAMP=$(date +%Y%m%d_%H%M%S)
PORT="${PORT:-8085}"
SOURCE="${1:-/root/varnai-farm-fresh.tar.gz}"
WEB_ROOT="/var/www/varnai-farm-fresh"
RELEASE_DIR="/var/www/releases/farm_fresh_${STAMP}"

mkdir -p "$RELEASE_DIR"

if [ -d "$SOURCE" ]; then
    echo "=== 1. Copying VarnaiFarmFresh from directory $SOURCE ==="
    cp -r "$SOURCE"/. "$RELEASE_DIR"/
    rm -rf "$RELEASE_DIR/.git" "$RELEASE_DIR/deploy_vps.sh"
elif [ -f "$SOURCE" ]; then
    echo "=== 1. Extracting VarnaiFarmFresh from $SOURCE ==="
    tar -xzf "$SOURCE" -C "$RELEASE_DIR"
else
    echo "ERROR: Source not found at $SOURCE"
    exit 1
fi

if [ ! -f "$RELEASE_DIR/index.html" ]; then
    echo "ERROR: $RELEASE_DIR/index.html not found after extraction!"
    ls -la "$RELEASE_DIR"
    exit 1
fi

chmod -R a+rX "$RELEASE_DIR"
chown -R www-data:www-data "$RELEASE_DIR" 2>/dev/null || true

if [ -d "$WEB_ROOT" ] && [ ! -L "$WEB_ROOT" ]; then
    rm -rf "$WEB_ROOT"
fi
ln -sfn "$RELEASE_DIR" "$WEB_ROOT"
ls -dt /var/www/releases/farm_fresh_* 2>/dev/null | tail -n +4 | xargs -r rm -rf

echo "=== 2. Configuring Nginx on 127.0.0.1:${PORT} (internal-only for Cloudflare Tunnel) ==="
cat > /etc/nginx/sites-available/varnai-farm-fresh <<NGINX
server {
    listen 127.0.0.1:${PORT};
    server_name _;

    root /var/www/varnai-farm-fresh;
    index index.html;

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml application/xml;

    location ~* \.(html|xml|txt)$ {
        add_header Cache-Control "no-cache, no-store, must-revalidate" always;
        try_files \$uri \$uri/ =404;
    }

    location ~* \.(css|js|png|jpg|jpeg|webp|svg|ico)$ {
        expires 30d;
        add_header Cache-Control "public, immutable" always;
        try_files \$uri =404;
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }
}

server {
    listen 80;
    server_name varnai.tech www.varnai.tech varnai.in www.varnai.in;

    root /var/www/varnai-farm-fresh;
    index index.html;

    gzip on;
    gzip_types text/plain text/css application/javascript application/json image/svg+xml application/xml;

    location ~* \.(html|xml|txt)$ {
        add_header Cache-Control "no-cache, no-store, must-revalidate" always;
        try_files \$uri \$uri/ =404;
    }

    location ~* \.(css|js|png|jpg|jpeg|webp|svg|ico)$ {
        expires 30d;
        add_header Cache-Control "public, immutable" always;
        try_files \$uri =404;
    }

    location / {
        try_files \$uri \$uri/ /index.html;
    }
}
NGINX

ln -sf /etc/nginx/sites-available/varnai-farm-fresh /etc/nginx/sites-enabled/varnai-farm-fresh
if command -v docker >/dev/null 2>&1; then
    docker rm -f varnai-farm-fresh 2>/dev/null || true
fi
nginx -t
systemctl restart nginx

if command -v certbot >/dev/null 2>&1; then
    echo "=== 2b. Ensuring HTTPS SSL certificates for varnai.tech and varnai.in ==="
    certbot --nginx -d varnai.tech -d www.varnai.tech --non-interactive --agree-tos --register-unsafely-without-email --redirect || true
    certbot --nginx -d varnai.in --non-interactive --agree-tos --register-unsafely-without-email --redirect || true
    systemctl reload nginx
fi

echo "=== 3. Verifying local Nginx response on port ${PORT} ==="
curl -fsSI "http://127.0.0.1:${PORT}/" | head -n 5
echo "=== DONE: VarnaiFarmFresh is live on port ${PORT}! ==="
echo "If using Cloudflare Tunnel, point varnai.tech and varnai.in to http://127.0.0.1:${PORT}"
