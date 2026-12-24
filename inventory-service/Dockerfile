FROM golang:1.26.12-alpine3.24 AS builder

WORKDIR /app

COPY go.mod go.sum ./
RUN go mod download

COPY . .

RUN CGO_ENABLED=0 GOOS=linux \
    go build -o inventory-service ./cmd

FROM gcr.io/distroless/static-debian12

WORKDIR /app
COPY --from=builder /app/inventory-service .

EXPOSE 8080
CMD ["./inventory-service"]
