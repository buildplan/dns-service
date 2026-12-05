# === Build stage: Install dependencies and dumb-init ===
FROM dhi.io/node:26.14.0-alpine3.24-dev@sha256:51010031c9526a10022806ec5813ff626a81f658fcfba88e554376211df791f0 AS builder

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
FROM dhi.io/node:26.14.0-alpine3.24@sha256:0602b71a3821bebcf3b4e621a977b970275eaf9f455ae25229ee18c95c33d975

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
