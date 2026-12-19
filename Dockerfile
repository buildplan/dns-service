# === Build stage: Install dependencies and dumb-init ===
FROM dhi.io/node:26.15.1-alpine3.24-dev@sha256:4c45b903efd2eea15777fb50dcccf3e88ccba706f9f829dd18e41b5e751ebd30 AS builder

WORKDIR /usr/src/app

# Install dumb-init for process management
RUN apk add --no-cache dumb-init

# Install all dependencies (including build-time Tailwind, MapLibre, and font assets)
COPY package.json package-lock.json* ./
RUN npm ci

# Copy App Code & Build Self-Hosted Frontend Assets
COPY . .
RUN npm run build && npm prune --omit=dev && npm cache clean --force

# === Final stage: Create minimal runtime image ===
FROM dhi.io/node:26.15.1-alpine3.24@sha256:31aed34013b55333701d80e22d2ec0c6a72c98ae55b8bf528985253cafa53edc

ENV NODE_ENV=production
ENV PATH=/app/node_modules/.bin:$PATH

# Copy dumb-init from builder
COPY --from=builder /usr/bin/dumb-init /usr/bin/dumb-init

# Copy application with dependencies from builder
COPY --from=builder --chown=node:node /usr/src/app /app

WORKDIR /app

# Expose Port 5050 (DNS Service)
EXPOSE 5050

# Start with dumb-init for proper signal handling
CMD ["dumb-init", "node", "server.js"]
