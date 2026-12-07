# Serve the pre-built React (Vite) app from dist/ with Nginx on port 3000.
# nginx-unprivileged runs as a non-root user (uid 101).
FROM nginxinc/nginx-unprivileged:1.28-alpine
COPY --chown=101:101 nginx.conf /etc/nginx/conf.d/default.conf
COPY --chown=101:101 dist/ /usr/share/nginx/html/
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1:3000/healthz || exit 1
