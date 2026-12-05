# ---------- Stage 1: build ----------
FROM node:20.17.0-slim AS build
WORKDIR /app
COPY demo-app/package.json demo-app/package-lock.json ./
RUN npm ci --omit=dev
COPY demo-app/service.js ./


# ---------- RUN-timr -----------
FROM node:20.17.0-slim AS runtime
WORKDIR /app
ENV NODE_ENV=production \
    PORT=8080

RUN groupadd --system appgroup && useradd --system --gid appgroup appuser

COPY --from=build --chown=appuser:appgroup /app ./

USER appuser
EXPOSE 8080

CMD ["node", "service.js"]
