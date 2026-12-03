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
        │  Traefik (TLS, HTTP/2, gzip) → container port 80
        ▼
node server.js: pages + /api/
```

This repo holds the code. The server configuration (Traefik labels, network, limits) lives in the
infrastructure repo [securityinmobility/cornelius.security.science](https://github.com/securityinmobility/cornelius.security.science),
file `learn-cybersecurity/docker-compose.yaml`.

## Image

`ghcr.io/securityinmobility/learn-cybersecurity`, built from the `Dockerfile` in the repo root.

- Base: `node:22-alpine`. No npm packages; `server.js` only uses Node's built-in modules.
- Files: `html/` → `/app/html/`, `phinder-server/server.js` → `/app/phinder-server/server.js`.
  `server.js` loads the cards from `../html/phinder/cards.js`, so the repo layout is kept under `/app`.
- One process, `node server.js`, as user `node` (not root). The server compose file also sets `read_only: true`;
  the server never writes files.
- `PORT=80`: a non-root process may bind port 80 because Docker (20.10+) allows unprivileged ports inside containers.
  Port 80 keeps the Traefik label the same as in the earlier nginx images, so watchtower can swap images without a compose change.
- `STATIC_DIR=/app/html`: the server also serves the pages. Without `STATIC_DIR` it serves only `/api/`.
- The label `org.opencontainers.image.source` links the GHCR package to this repo.
- Only the tag `:latest` is pushed. Rollback = revert the commit and push.

## What server.js does for HTTP

Before, nginx did this; now `server.js` does it itself:

- Static files: only `GET`/`HEAD` (else 405); a directory serves its `index.html`; types for `.html`, `.js`, `.css`, `.png`, `.svg`.
- Path check: the resolved file must be inside `STATIC_DIR` (`STATIC_DIR + path.sep` prefix), else 403.
- Caching: `Cache-Control: no-cache` plus `Last-Modified`; an unchanged file answers `304` to `If-Modified-Since`.
- Security headers on every response (pages, API, live updates): `Content-Security-Policy`, `X-Content-Type-Options`,
  `Referrer-Policy`, `Permissions-Policy` (same values as the former `nginx.conf`). No `Server` header.
- Request bodies over 2 KB are rejected (API).
- `keepAliveTimeout` is 95 s, longer than Traefik's 90 s idle timeout for backend connections, so Traefik never reuses
  a connection Node has just closed (would be a 502).
- No logs.

TLS, HTTP/2 to the browser and gzip are Traefik's job (labels in the server compose file; gzip skips `text/event-stream`).

## Workflow

`.github/workflows/build.yaml`:

- Triggers: push to `main`, every Monday 04:00 UTC, manual (`workflow_dispatch`).
- The weekly run exists because the server does not pull `node` itself. Without a rebuild,
  base image security updates would never reach it. `pull: true` always fetches the newest base image.
- In a public repository, GitHub disables scheduled workflows after 60 days without repository activity.
  Re-enable it in the Actions tab if that happens.
- Platform: `linux/amd64` only (the cornelius server is x86_64).
- Login with the workflow's `GITHUB_TOKEN` (`packages: write`), no extra secrets.

## Server

- The server's Docker login (`/root/.docker/config.json`, also mounted into watchtower) must be able to pull the package.
- First start or manual update, in `learn-cybersecurity/` of the infrastructure repo:

  ```
  docker compose pull && docker compose up -d --remove-orphans
  ```

- After that, watchtower replaces the container when a new `:latest` appears.

## Things to know

- A change is live only after the build has finished and watchtower has checked (every 10 min).
- Every new image restarts the container. Phinder rooms live in memory only, so open rooms are gone.
  This also happens after the weekly rebuild (Monday morning).
- Local testing (`docker-compose.local.yaml`) builds the same image and mounts `html/` and `server.js` over it:
  HTML edits are live, `server.js` / `cards.js` edits need a container restart.
- Without Docker: `cd phinder-server`, `STATIC_DIR=../html node server.js`, open http://localhost:3000.
