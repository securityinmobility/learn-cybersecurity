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

Plain HTML changes are live right away. After changes to `nginx.conf`, `phinder-server/` or `html/phinder/cards.js`,
restart the container (`docker compose -f docker-compose.local.yaml restart`).

## Deployment

Every push to `main` builds one image and pushes it to GHCR (`.github/workflows/build.yaml`):
`ghcr.io/securityinmobility/learn-cybersecurity:latest`. It runs both services in one container:

- nginx: serves `html/` and forwards `/api/` to the Phinder server
- Phinder server (`phinder-server/server.js`): online rooms, listens on `127.0.0.1:3000` only, so only nginx reaches it

The server runs it with the compose file in the infrastructure repo
([securityinmobility/cornelius.security.science](https://github.com/securityinmobility/cornelius.security.science), `learn-cybersecurity/docker-compose.yaml`).
Watchtower pulls new images on its next check (every 10 min).

Every new image restarts the container, which closes all open Phinder rooms. Don't push during a workshop.

Details: [docs/deployment.md](docs/deployment.md).

## Where things are

- `html/` static pages (no build step, no external resources)
- `html/phinder/cards.js` all Phinder messages and red-flag labels
- `phinder-server/server.js` online rooms, no dependencies
- `nginx.conf` headers, CSP, no access logs
- `Dockerfile` the image (nginx + Phinder server in one container)
- `.github/workflows/build.yaml` builds and pushes the image
- `docker-compose.local.yaml` local testing: builds the image, mounts `html/`, `nginx.conf`, `server.js` (not used on the server)

## Privacy

No cookies, no localStorage, no tracking, no third-party resources, no access logs.
The Phinder server keeps rooms in memory only (no names, no IPs); a room is gone when it is closed or after 2 h idle.
The browser keeps the theme choice and the current room ID in sessionStorage (this tab only).
