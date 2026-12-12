# Dependências instaladas pelo bun.lock (o package-lock.json está desatualizado).
FROM oven/bun:1.3.9-slim AS deps
WORKDIR /app
COPY package.json bun.lock ./
# better-sqlite3 só serve ao drizzle-kit em dev; a API usa bun:sqlite, então não compilamos nada nativo.
RUN bun install --frozen-lockfile --ignore-scripts

# API Elysia (Bun + SQLite)
FROM oven/bun:1.3.9-slim AS api
WORKDIR /app
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY package.json tsconfig.json ./
COPY server ./server
COPY lib ./lib
RUN mkdir /data && chown bun:bun /data
USER bun
EXPOSE 3001
CMD ["sh", "-c", "bun run lib/db/init.ts && exec bun run server/index.ts"]

# Build do Next.js
FROM node:24-slim AS web-build
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1
# Vazio = o navegador chama /api no mesmo domínio e o Traefik encaminha para a API.
ENV NEXT_PUBLIC_API_URL=""
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN node_modules/.bin/next build

# Frontend
FROM node:24-slim AS web
WORKDIR /app
ENV NODE_ENV=production NEXT_TELEMETRY_DISABLED=1 HOSTNAME=0.0.0.0 PORT=3000
COPY --from=web-build --chown=node:node /app/.next/standalone ./
COPY --from=web-build --chown=node:node /app/.next/static ./.next/static
USER node
EXPOSE 3000
CMD ["node", "server.js"]
