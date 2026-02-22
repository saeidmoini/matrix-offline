# Matrix Offline Operation Guide

This repository is prepared for a private Matrix deployment that must keep working without external internet.

## What is enforced in this repo

- All container images are pinned by digest in `docker-compose.yml`.
- `pull_policy: never` is set for all services.
- Firewall scripts are provided to block new outbound internet connections from Matrix containers while keeping inbound service access.
- Element config disables integration endpoints and third-party login defaults.
- Synapse template keeps federation disabled and token-based registration enabled.

## One-time preparation (while internet is available)

1. Pull required images once:
```bash
docker compose pull
```

2. Export images for backup/transfer:
```bash
./scripts/export-images.sh
```

3. Keep the generated tar file in offline storage.

## Bring up in offline mode

1. If needed, import saved images:
```bash
./scripts/import-images.sh /path/to/matrix-images-YYYYmmdd_HHMMSS.tar
```

2. Ensure `.env` and `config/synapse/homeserver.yaml` are present.

3. Start services:
```bash
docker compose up -d
```

4. Apply egress block policy (required for strict offline operation):
```bash
sudo ./scripts/offline-firewall-apply.sh
```

5. Run offline validation:
```bash
./scripts/offline-validate.sh --require-egress-block
```

## Important

- Keep `config/synapse/homeserver.yaml` private (it contains secrets).
- Keep `data/` private (database, keys, media).
- If you recreate this stack elsewhere, restore `data/synapse` and `data/postgres` from backups before starting.
- To temporarily disable the egress block policy:
```bash
sudo ./scripts/offline-firewall-remove.sh
```
