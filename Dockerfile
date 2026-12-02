# One image with both services, built and pushed by .github/workflows/build.yaml
# to ghcr.io/securityinmobility/learn-cybersecurity:
#   - nginx: serves html/, forwards /api/ to the Phinder server
#   - Phinder server (plain Node, no dependencies): online rooms, on 127.0.0.1:3000 only
FROM nginx:mainline-alpine
LABEL org.opencontainers.image.source=https://github.com/securityinmobility/learn-cybersecurity
RUN apk add --no-cache nodejs su-exec
COPY nginx.conf /etc/nginx/nginx.conf
COPY html/ /usr/share/nginx/html/
COPY phinder-server/server.js /app/server.js
ENV CARDS_PATH=/usr/share/nginx/html/phinder/cards.js \
    HOST=127.0.0.1
# Phinder server as the unprivileged nginx user, restarted if it crashes.
# nginx runs in the foreground; if it stops, the container stops and Docker restarts it.
ENTRYPOINT ["/bin/sh", "-c", "(while true; do su-exec nginx node /app/server.js; sleep 1; done) & exec nginx -g 'daemon off;'"]
