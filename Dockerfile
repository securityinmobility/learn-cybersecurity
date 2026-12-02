# Two images from one file, built and pushed by .github/workflows/build.yaml:
#   --target web      -> ghcr.io/securityinmobility/learn-cybersecurity
#   --target phinder  -> ghcr.io/securityinmobility/learn-cybersecurity-phinder

# nginx: serves html/, forwards /api/ to the Phinder server
FROM nginx:mainline-alpine AS web
LABEL org.opencontainers.image.source=https://github.com/securityinmobility/learn-cybersecurity
COPY nginx.conf /etc/nginx/nginx.conf
COPY html/ /usr/share/nginx/html/

# Phinder online rooms (plain Node, no dependencies).
# server.js loads ../html/phinder/cards.js, so the repo layout is kept under /app.
FROM node:22-alpine AS phinder
LABEL org.opencontainers.image.source=https://github.com/securityinmobility/learn-cybersecurity
WORKDIR /app/phinder-server
COPY phinder-server/server.js ./
COPY html/phinder/cards.js /app/html/phinder/cards.js
USER node
CMD ["node", "server.js"]
