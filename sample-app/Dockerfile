# Intentionally has some fixable demo issues for the pipeline to find
FROM node:18-alpine

# DEMO: This sets a secret in ENV - Hadolint/Semgrep will flag this
# ENV API_KEY=demo-not-a-real-secret-12345

WORKDIR /app

COPY package*.json ./
RUN npm ci --only=production

COPY src/ ./src/

# DEMO: Running as root is flagged by Hadolint (add USER node to fix)
# USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD wget -qO- http://localhost:3000/health || exit 1

CMD ["node", "src/app.js"]
