# Node.js is build-only. Keep the security patch and reviewed image digest explicit.
FROM node:24.24.0-alpine3.24@sha256:0a86784c21bbebb1d901d01fcfb06659da580c0d7e81a712d93e4fa2fb3a89f0 AS build

WORKDIR /app
ARG NODE_MAX_OLD_SPACE_SIZE=768
ENV NODE_OPTIONS="--max-old-space-size=${NODE_MAX_OLD_SPACE_SIZE}"
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# Strict type checking runs in the normal build/CI quality gate. The image stage
# bundles only, avoiding a redundant TypeScript heap peak on memory-limited VPS
# builders while producing the same Vite assets.
RUN npm run build:bundle

# Static serving needs no curl or optional XML/image/JavaScript modules.
FROM nginx:1.31.11-alpine3.24-slim@sha256:16e1ee2677b0d3bd86f318c5d92e53e77fd84ee60a51313f712b805367059865

COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget --quiet --tries=1 --spider http://127.0.0.1:8080/healthz || exit 1
