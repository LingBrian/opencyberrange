FROM node:22-alpine AS builder
ARG NPM_CONFIG_REGISTRY=https://registry.npmjs.org

WORKDIR /app

# Copy package files
COPY package*.json ./

# npm redirects registry.npmjs.org lock entries to NPM_CONFIG_REGISTRY, but
# treats other absolute URLs as fixed. Normalize the legacy mirror prefix in
# the build copy only; versions and integrity hashes stay pinned.
ARG TARGETARCH
RUN --mount=type=cache,id=ocr-web-npm-${TARGETARCH},target=/root/.npm,sharing=locked \
    sed -i 's|"resolved": "https://mirrors\.huaweicloud\.com/repository/npm/|"resolved": "https://registry.npmjs.org/|g' package-lock.json && \
    npm ci

# Copy source files
COPY . .

# Build the application
RUN npm run build

# Production stage - serve with nginx
FROM nginx:alpine

# Copy built files from builder
COPY --from=builder /app/dist /usr/share/nginx/html

# Copy pre-built wiki and download binaries if they exist in the build context.
# On a fresh clone without wiki/ or binaries/, the build creates empty placeholder
# dirs via the .dockerignore-safe pattern below. If the dirs exist, their contents
# are copied into the image.
# Wiki content is a single namespaced tree: wiki/range/<slug>/, wiki/course/<slug>/,
# and wiki/index.html. One COPY bakes it all in. The [i] glob keeps the build from
# failing on a fresh clone without the wiki/ dir.
RUN mkdir -p /usr/share/nginx/wiki /usr/share/nginx/downloads
COPY wiki/ /usr/share/nginx/wiki/
COPY binaries/ /usr/share/nginx/downloads/

# Copy nginx configuration (HTTP default + SSL variant)
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY nginx-ssl.conf /etc/nginx/conf.d/nginx-ssl.conf

# Entrypoint auto-detects TLS certs and swaps config
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

EXPOSE 80 443

ENTRYPOINT ["/docker-entrypoint.sh"]

