# ===== Build stage =====
FROM node:20-alpine3.23 AS builder

WORKDIR /app

# Copy package files trước để tận dụng cache
COPY package*.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --prefer-offline --no-audit --no-fund

# Copy source code
COPY . .

# Build frontend (Vite -> dist/)
RUN npm run build

# ===== Runtime stage =====
FROM nginx:alpine3.23

# Pull in latest security fixes from the Alpine repo
RUN apk --no-cache upgrade

# Copy static files từ builder
COPY --from=builder /app/dist /usr/share/nginx/html

# Custom nginx config: SPA + reverse proxy API to gateway
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
