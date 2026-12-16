# syntax=docker/dockerfile:1.7
# =============================================================================
# Static site -> nginx (non-root) for Coolify. Template: templates/static-nginx
#
# Works for:
#   - Vite / CRA / Astro builds          (BUILD_COMMAND="npm run build", OUTPUT_DIR=dist|build)
#   - Next.js static export              (output: 'export' -> OUTPUT_DIR=out)
#   - plain HTML repos without package.json (STATIC_ROOT=. or a sub-folder like public)
# Runtime: nginxinc/nginx-unprivileged (runs as uid 101, listens on 8080), ~5-15 MB RAM.
#   https://hub.docker.com/r/nginxinc/nginx-unprivileged
#
# Build args (set in Coolify as build variables, or edit the defaults):
#   BUILD_COMMAND   default "npm run build"
#   OUTPUT_DIR      default "dist"
#   STATIC_ROOT     only for repos without package.json; default "."
#   SPA_FALLBACK    "true" = unknown paths serve /index.html (client-side router)
#
# Coolify: Build pack Dockerfile | Ports Exposes 8080 | Healthcheck path /healthz port 8080
#          Resource Limits: memory 32m
# =============================================================================
ARG NODE_IMAGE=node:22-alpine
ARG NGINX_IMAGE=nginxinc/nginx-unprivileged:stable-alpine

# ---------------------------------------------------------------- build
FROM ${NODE_IMAGE} AS build
WORKDIR /src
COPY . .
ARG BUILD_COMMAND="npm run build"
ARG OUTPUT_DIR=dist
ARG STATIC_ROOT=.
ARG SPA_FALLBACK=false
ARG SOURCE_COMMIT=unknown
ENV NEXT_TELEMETRY_DISABLED=1
RUN --mount=type=cache,target=/root/.npm \
    set -eu; \
    if [ -f package.json ]; then \
      if [ -f package-lock.json ]; then npm ci --no-audit --no-fund; \
      elif [ -f pnpm-lock.yaml ]; then corepack enable pnpm && pnpm install --frozen-lockfile; \
      elif [ -f yarn.lock ]; then corepack enable yarn && yarn install --frozen-lockfile; \
      else echo "ERROR: package.json without lockfile" >&2; exit 1; fi; \
      sh -c "$BUILD_COMMAND"; \
      test -d "$OUTPUT_DIR" || { echo "ERROR: OUTPUT_DIR '$OUTPUT_DIR' not produced by '$BUILD_COMMAND'" >&2; exit 1; }; \
      mkdir -p /out && cp -a "$OUTPUT_DIR"/. /out/; \
    else \
      mkdir -p /out && cp -a "$STATIC_ROOT"/. /out/; \
      rm -rf /out/.git /out/nginx /out/Dockerfile /out/.dockerignore /out/vercel.json /out/README.md; \
    fi; \
    test -f /out/index.html || echo "WARN: no index.html in output" >&2; \
    printf '%s\n' "$SOURCE_COMMIT" > /out/version.txt; \
    mkdir -p /conf; \
    if [ "$SPA_FALLBACK" = "true" ]; then cp nginx/spa.conf /conf/default.conf; else cp nginx/static.conf /conf/default.conf; fi; \
    cp nginx/headers.inc /conf/headers.inc

# ---------------------------------------------------------------- runtime
FROM ${NGINX_IMAGE} AS runner
# The base image lags behind nginx security releases (Dec 2026: still 1.30.6 with known critical CVEs), so nginx
# comes from nginx.org (signing key ships in the image) and the rest from Alpine. The unused dynamic modules are
# removed because they pin the old nginx. For newer fixes raise NGINX_PKG (nginx.org/packages/alpine) and push.
ARG NGINX_PKG=1.30.9-r1
USER root
RUN apk del --no-network nginx-module-geoip nginx-module-image-filter nginx-module-njs nginx-module-xslt \
 && apk add --no-cache --upgrade --repository https://nginx.org/packages/alpine/v3.24/main nginx=${NGINX_PKG} \
 && apk upgrade --no-cache \
 && nginx -v
USER 101
# base image already runs as uid 101 (nginx) and listens on 8080
COPY --from=build --chown=101:101 /conf/default.conf /etc/nginx/conf.d/default.conf
COPY --from=build --chown=101:101 /conf/headers.inc /etc/nginx/conf.d/headers.inc
COPY --from=build --chown=101:101 /out/ /usr/share/nginx/html/
USER 101
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
