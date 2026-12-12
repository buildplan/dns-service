# === Build stage: Install dependencies and dumb-init ===
FROM dhi.io/node:26.15.0-alpine3.24-dev@sha256:3257a5238babaf37ff7e84daf770d77ce6f0a29106fbc48a44a263ebf6685f70 AS builder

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
FROM dhi.io/node:26.15.0-alpine3.24@sha256:0ca3d0b6df7c59b6b3145673df12fde368efddc98a412f6ec515b97184409576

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
