# Build and deployment

```
push to main / weekly / manual
        │
        ▼
GitHub Actions (.github/workflows/build.yaml)
        │  docker build (linux/amd64)
        ▼
GHCR: learn-cybersecurity:latest
        │  watchtower on the server checks every 10 min
        ▼
cornelius server: learn-cybersecurity/docker-compose.yaml (infrastructure repo)
```

This repo holds the code. The server configuration (Traefik labels, network, limits) lives in the
infrastructure repo [securityinmobility/cornelius.security.science](https://github.com/securityinmobility/cornelius.security.science),
file `learn-cybersecurity/docker-compose.yaml`.

## Image

`ghcr.io/securityinmobility/learn-cybersecurity`, built from the `Dockerfile` in the repo root.
One container runs both services:

| Process | Runs as | Listens on | Files |
|---|---|---|---|
| nginx (main process) | master root, workers `nobody` | `:80` (Traefik routes here) | `nginx.conf` → `/etc/nginx/nginx.conf`, `html/` → `/usr/share/nginx/html/` |
| Phinder server (`node`) | `nginx` (unprivileged, via `su-exec`) | `127.0.0.1:3000` | `phinder-server/server.js` → `/app/server.js` |

- Base: `nginx:mainline-alpine`, plus `nodejs` and `su-exec` from Alpine's package repository.
- nginx forwards `/api/` to `http://127.0.0.1:3000`. The Phinder server only listens on localhost (`HOST=127.0.0.1`),
  so nothing outside the container can reach it directly.
- The Phinder server reads the cards from the copy nginx serves (`CARDS_PATH=/usr/share/nginx/html/phinder/cards.js`).
- Start: a shell runs the Phinder server in a loop (restarted 1 s after a crash), then replaces itself with nginx.
  If nginx stops, the container stops and Docker (`restart: always`) starts it again.
  `docker stop` sends SIGQUIT (from the nginx base image), so nginx shuts down gracefully.
- The label `org.opencontainers.image.source` links the GHCR package to this repo.
- Only the tag `:latest` is pushed. Rollback = revert the commit and push.

## Workflow

`.github/workflows/build.yaml`:

- Triggers: push to `main`, every Monday 04:00 UTC, manual (`workflow_dispatch`).
- The weekly run exists because the server no longer pulls `nginx` / `node` itself. Without a rebuild,
  base image and Alpine package security updates would never reach it. `pull: true` always fetches the newest base image.
- In a public repository, GitHub disables scheduled workflows after 60 days without repository activity.
  Re-enable it in the Actions tab if that happens.
- Platform: `linux/amd64` only (the cornelius server is x86_64).
- Login with the workflow's `GITHUB_TOKEN` (`packages: write`), no extra secrets.

## Server

- The server's Docker login (`/root/.docker/config.json`, also mounted into watchtower) must be able to pull the package.
- First start or manual update, in `learn-cybersecurity/` of the infrastructure repo:

  ```
  docker compose pull && docker compose up -d
  ```

- After that, watchtower replaces the container when a new `:latest` appears.

## Things to know

- A change is live only after the build has finished and watchtower has checked (every 10 min).
- Every new image restarts the container. Phinder rooms live in memory only, so open rooms are gone.
  This also happens after the weekly rebuild (Monday morning).
- Local testing (`docker-compose.local.yaml`) builds the same image and mounts `html/`, `nginx.conf` and
  `server.js` over it, so edits only need a container restart.
- Running `node phinder-server/server.js` directly (without `HOST`) listens on all interfaces, as before;
  `STATIC_DIR=../html` makes it serve the site too (local testing only).
