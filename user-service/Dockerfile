# ===== Build stage =====
FROM golang:1.26.12-alpine3.24 AS builder

WORKDIR /app

# copy go mod trước để cache dependency
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download

# copy source
COPY . .

# build binary
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=linux \
    go build -trimpath -ldflags="-s -w" -o user-service ./cmd

# ===== Runtime stage =====
FROM gcr.io/distroless/static-debian12:nonroot

WORKDIR /app

COPY --from=builder /app/user-service .
COPY --from=builder /app/migrations ./migrations

EXPOSE 8080

CMD ["./user-service"]

# trigger CI/CD test

# trigger single-service CI test
