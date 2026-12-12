# ── Stage 1: Builder ──────────────────────────────────────────────────────────
FROM node:20-alpine AS builder

RUN apk add --no-cache openssl libc6-compat

WORKDIR /app

# Install dependencies cleanly
COPY package*.json ./
COPY prisma ./prisma/
RUN npm install --legacy-peer-deps --no-audit --no-fund

# Copy source files & build scripts
COPY tsconfig.json ./
COPY src ./src/
COPY scripts ./scripts/

# Generate Prisma client & compile TypeScript
RUN npm run build

# ── Stage 2: Production Image ─────────────────────────────────────────────────
FROM node:20-alpine AS production

RUN apk add --no-cache openssl libc6-compat

WORKDIR /app

# Install only production deps without running postinstall scripts
COPY package*.json ./
RUN npm install --omit=dev --ignore-scripts --legacy-peer-deps --no-audit --no-fund && npm cache clean --force

# Copy built artifacts and generated Prisma engine/client
COPY --from=builder /app/dist ./dist
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=builder /app/node_modules/@prisma ./node_modules/@prisma

# Non-root user for security
RUN addgroup -g 1001 -S orbit && adduser -S orbit -u 1001
USER orbit

EXPOSE 5000

CMD ["node", "dist/server.js"]
