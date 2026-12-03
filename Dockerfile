# Built and pushed by .github/workflows/build.yaml to ghcr.io/securityinmobility/learn-cybersecurity.
# One Node process (no dependencies) serves the pages (html/) and the Phinder online rooms (/api/).
FROM node:22-alpine
LABEL org.opencontainers.image.source=https://github.com/securityinmobility/learn-cybersecurity
# server.js loads ../html/phinder/cards.js, so the repo layout is kept under /app
COPY html/ /app/html/
COPY phinder-server/server.js /app/phinder-server/server.js
WORKDIR /app/phinder-server
# Port 80 as non-root works because Docker (20.10+) allows unprivileged ports inside containers.
ENV STATIC_DIR=/app/html \
    PORT=80
USER node
EXPOSE 80
CMD ["node", "server.js"]
