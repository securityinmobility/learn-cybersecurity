# Build and deployment

```
push to main / weekly / manual
        │
        ▼
GitHub Actions (.github/workflows/build.yaml)
        │  docker build --target web, --target phinder (linux/amd64)
        ▼
GHCR: learn-cybersecurity:latest, learn-cybersecurity-phinder:latest
        │  watchtower on the server checks every 10 min
        ▼
cornelius server: learn-cybersecurity/docker-compose.yaml (infrastructure repo)
```

This repo holds the code. The server configuration (Traefik labels, networks, limits) lives in the
infrastructure repo [securityinmobility/cornelius.security.science](https://github.com/securityinmobility/cornelius.security.science),
file `learn-cybersecurity/docker-compose.yaml`.

## Images

Both come from the one `Dockerfile` in the repo root.

| Target | Image | Base | Contents | Runs as |
|---|---|---|---|---|
| `web` | `ghcr.io/securityinmobility/learn-cybersecurity` | `nginx:mainline-alpine` | `nginx.conf` → `/etc/nginx/nginx.conf`, `html/` → `/usr/share/nginx/html/` | nginx default |
| `phinder` | `ghcr.io/securityinmobility/learn-cybersecurity-phinder` | `node:22-alpine` | `phinder-server/server.js` → `/app/phinder-server/`, `html/phinder/cards.js` → `/app/html/phinder/` | `node` |

- The Phinder server loads the cards from `../html/phinder/cards.js` (relative to `server.js`), so the image keeps
  the repo layout under `/app`. `CARDS_PATH` can override this but is not set.
- The Phinder server listens on port 3000. nginx reaches it as `phinder:3000` (network alias set in the server compose file).
- Both images carry the label `org.opencontainers.image.source`, which links the GHCR packages to this repo.
- Only the tag `:latest` is pushed. Rollback = revert the commit and push.

## Workflow

`.github/workflows/build.yaml`:

- Triggers: push to `main`, every Monday 04:00 UTC, manual (`workflow_dispatch`).
- The weekly run exists because the server no longer pulls `nginx` / `node` itself. Without a rebuild,
  base image security updates would never reach it. `pull: true` always fetches the newest base image.
- In a public repository, GitHub disables scheduled workflows after 60 days without repository activity.
  Re-enable it in the Actions tab if that happens.
- Platform: `linux/amd64` only (the cornelius server is x86_64).
- Login with the workflow's `GITHUB_TOKEN` (`packages: write`), no extra secrets.

## Server

- The server's Docker login (`/root/.docker/config.json`, also mounted into watchtower) must be able to pull both packages.
- First start or manual update, in `learn-cybersecurity/` of the infrastructure repo:

  ```
  docker compose pull && docker compose up -d
  ```

- After that, watchtower replaces the containers when a new `:latest` appears.

## Things to know

- A change is live only after the build has finished and watchtower has checked (every 10 min).
- Every new image restarts its container. Phinder rooms live in memory only, so open rooms are gone.
  This also happens after the weekly rebuild (Monday morning).
- Local testing uses `docker-compose.local.yaml` with bind mounts, not the images. To build the images locally:

  ```
  docker build --target web -t learn-cybersecurity .
  docker build --target phinder -t learn-cybersecurity-phinder .
  ```
