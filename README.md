# learn.security.science

Small demos for security workshops (THI).

- `/passwords/` Behind the Login: how websites store passwords, cracking, 2FA
- `/phinder/` Phinder: phish or legit? Solo, or together in a room (projector + phones)

## Run locally

```
docker compose -f docker-compose.local.yaml up -d --build
```

Then open http://localhost:8080. Stop with `docker compose -f docker-compose.local.yaml down`.

To try the online mode, create a room in one tab and join with the code in a second tab (or a private window).
Phones in the same network can use `http://<your-ip>:8080/phinder/` (may be blocked by the firewall or the network).

Plain HTML changes are live right away. After changes to `phinder-server/` or `html/phinder/cards.js`,
restart the container (`docker compose -f docker-compose.local.yaml restart`).

Without Docker (Node only): `cd phinder-server`, then `STATIC_DIR=../html node server.js` (PowerShell: `$env:STATIC_DIR='../html'; node server.js`)
and open http://localhost:3000.

## Deployment

Every push to `main` builds one image and pushes it to GHCR (`.github/workflows/build.yaml`):
`ghcr.io/securityinmobility/learn-cybersecurity:latest`. One Node process (`phinder-server/server.js`, no dependencies)
serves the pages from `html/` and the Phinder online rooms under `/api/`.

The server runs it with the compose file in the infrastructure repo
([securityinmobility/cornelius.security.science](https://github.com/securityinmobility/cornelius.security.science), `learn-cybersecurity/docker-compose.yaml`).
Watchtower pulls new images on its next check (every 10 min).

Every new image restarts the container, which closes all open Phinder rooms. Don't push during a workshop.

Details: [docs/deployment.md](docs/deployment.md).

## Where things are

- `html/` static pages (no build step, no external resources)
- `html/phinder/cards.js` all Phinder messages and red-flag labels
- `phinder-server/server.js` online rooms and static pages, security headers (CSP), no logs, no dependencies
- `Dockerfile` the image (`node:22-alpine`, runs as `node`)
- `.github/workflows/build.yaml` builds and pushes the image
- `docker-compose.local.yaml` local testing: builds the image, mounts `html/` and `server.js` (not used on the server)

## Privacy

No cookies, no localStorage, no tracking, no third-party resources, no access logs.
The Phinder server keeps rooms in memory only (no names, no IPs); a room is gone when it is closed or after 2 h idle.
The browser keeps the theme choice and the current room ID in sessionStorage (this tab only).
