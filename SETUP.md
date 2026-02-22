# Matrix Synapse + Element (Docker Compose)

This project is configured for:
- Domain: chat.irani-site.ir
- Public IP: 185.239.0.120
- Federation: disabled
- Registration: invite-only

## Prerequisites (Ubuntu 22.04/24.04)

Install Docker + Compose and UFW:

```bash
sudo apt update
sudo apt install -y docker.io docker-compose-plugin ufw
sudo systemctl enable --now docker
```

Optional: allow your user to run Docker without sudo (log out/in after):

```bash
sudo usermod -aG docker $USER
```

## DNS

Create an A record:
- `chat.irani-site.ir` -> `185.239.0.120`

## 1) Generate Synapse keys and base files

This generates the signing key and log config into `./data/synapse`.

```bash
docker run -it --rm \
  -v "$(pwd)/data/synapse:/data" \
  -e SYNAPSE_SERVER_NAME=chat.irani-site.ir \
  -e SYNAPSE_REPORT_STATS=no \
  matrixdotorg/synapse:latest generate
```

## 2) Start services

```bash
docker compose up -d postgres synapse element nginx
```

## Persian UI (RTL + fonts)

This project ships Vazirmatn WOFF2 files in `config/element/fonts` and sets a custom theme in `config/element/config.json`.
If you change fonts, keep the WOFF2 files in that folder and restart the element container:

```bash
docker compose restart element
```

## 3) Install and configure host Nginx + Certbot

```bash
sudo apt install -y nginx certbot
sudo mkdir -p /var/www/certbot
```

Create initial HTTP-only vhost:

```bash
sudo tee /etc/nginx/sites-available/chat.irani-site.ir.conf > /dev/null <<'EOF'
server {
  listen 80;
  server_name chat.irani-site.ir;

  location /.well-known/acme-challenge/ { root /var/www/certbot; }
  location / { return 301 https://$host$request_uri; }
}
EOF
sudo ln -s /etc/nginx/sites-available/chat.irani-site.ir.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
```

## 4) Obtain Let’s Encrypt certificate

Replace the email before running:

```bash
sudo certbot certonly --webroot \
  -w /var/www/certbot \
  -d chat.irani-site.ir \
  --email you@example.com \
  --agree-tos --no-eff-email
```

## 5) Enable HTTPS reverse proxy (host -> container)

```bash
sudo tee /etc/nginx/sites-available/chat.irani-site.ir.conf > /dev/null <<'EOF'
server {
  listen 80;
  server_name chat.irani-site.ir;

  location /.well-known/acme-challenge/ { root /var/www/certbot; }
  location / { return 301 https://$host$request_uri; }
}

server {
  listen 443 ssl http2;
  server_name chat.irani-site.ir;

  ssl_certificate /etc/letsencrypt/live/chat.irani-site.ir/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/chat.irani-site.ir/privkey.pem;

  client_max_body_size 50M;

  location /.well-known/acme-challenge/ { root /var/www/certbot; }

  location / {
    proxy_pass http://127.0.0.1:8080;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
  }
}
EOF
sudo nginx -t && sudo systemctl reload nginx
```

## 6) Enable certbot auto-renew

```bash
sudo systemctl enable --now certbot.timer
```

## 7) Create initial admin user (invite-only)

```bash
docker compose exec synapse register_new_matrix_user \
  -c /data/homeserver.yaml \
  http://localhost:8008 \
  -u admin \
  -p 'STRONG_PASSWORD_HERE' \
  --admin
```

## 8) Firewall rules (minimal)

```bash
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

## 9) Backups (daily)

Make scripts executable:

```bash
chmod +x ./scripts/backup.sh ./scripts/healthcheck.sh
```

Add cron job (daily at 03:00):

```bash
( crontab -l 2>/dev/null; echo "0 3 * * * /path/to/massanger/scripts/backup.sh >> /path/to/massanger/backups/backup.log 2>&1" ) | crontab -
```

## Verification

Check containers:

```bash
docker compose ps
```

Check Synapse endpoint:

```bash
curl -fsS https://chat.irani-site.ir/_matrix/client/versions
```

Check Element Web:
- Open `https://chat.irani-site.ir` in a browser
- Log in with the admin user
- Go to Settings -> General -> Language, select Persian/فارسی

Check TLS:

```bash
curl -I https://chat.irani-site.ir
```

## Troubleshooting

- Nginx fails to start: likely missing certs. Re-check step 2.
- Certbot fails HTTP-01: confirm DNS A record points to `185.239.0.120` and port 80 is open.
- Synapse can’t connect to Postgres: check `POSTGRES_PASSWORD` in `.env` matches `homeserver.yaml`.
- Registration not working: invite-only means only admins can create users. Use `register_new_matrix_user`.
- 502 from Nginx: check `docker compose logs -f synapse` and `docker compose logs -f nginx`.

## Upgrade plan

1. Take a backup: `./scripts/backup.sh`
2. Pull new images: `docker compose pull`
3. Restart: `docker compose up -d`
4. Check logs: `docker compose logs -f synapse`
5. Verify endpoints using the verification steps above.
