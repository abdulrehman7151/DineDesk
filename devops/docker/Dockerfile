# DineDesk — multi-stage Dockerfile (Next.js 16, Prisma 7, MySQL/MariaDB)
# Build context MUST be the DineDesk repo root (where package.json lives),
# e.g. docker build -f docker/Dockerfile -t dinedesk:latest .
# (In this project the file lives in docker/ and is copied into the repo root
#  at Jenkins build time — see Jenkinsfile stage "Docker Build & Push".)
# NOTE: DineDesk's next.config.ts does NOT set output:'standalone', so there
# is no .next/standalone/server.js. The runner therefore uses `npm start`
# (next start) with the full .next build output — no app-code change needed.
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci

FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# DATABASE_URL is needed at build time by `prisma generate` / `next build`.
# A dummy value is enough for the build; the real one is injected at runtime.
ENV DATABASE_URL="mysql://dinedesk:placeholder@localhost:3306/dinedesk"
ENV NEXT_TELEMETRY_DISABLED=1
RUN npx prisma generate
RUN npm run build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
RUN addgroup --system --gid 1001 nodejs && adduser --system --uid 1001 nextjs
COPY package.json package-lock.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/public ./public
COPY --from=builder /app/.next ./.next
COPY --from=builder /app/prisma ./prisma
# Prisma 7 loads its datasource URL from prisma.config.ts at the project
# root — without it `prisma migrate deploy` fails in the init container.
COPY --from=builder /app/prisma.config.ts ./prisma.config.ts
# Source files arrive with 660 modes (owner+group only, no world-read);
# the nextjs user below must be able to read them (prisma schema, package.json).
RUN chmod -R a+rX /app
USER nextjs
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD wget -qO- http://127.0.0.1:3000/ || exit 1
CMD ["npm", "start"]
