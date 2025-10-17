    FROM golang:1.24.5-alpine AS backend-builder

    WORKDIR /app/backend
    COPY backend/go.mod backend/go.sum ./
    RUN go mod download

    COPY backend/ .
    RUN go build -o /app/server .

    # ================================
    # 🏗 Etapa 2 — Build do Frontend (Nuxt)
    # ================================
    FROM node:22.17.1-alpine AS frontend-builder

    WORKDIR /app/frontend
    COPY frontend/package*.json ./
    RUN npm install

    COPY frontend/ .
    RUN npm run build

    # ================================
    # 🚀 Etapa Final — Execução
    # ================================
    FROM alpine:latest

    # Instala dependências mínimas (para rodar o binário Go)
    RUN apk add --no-cache nodejs npm libc6-compat

    WORKDIR /app

    # Copia backend e frontend compilados
    COPY --from=backend-builder /app/server ./server
    COPY --from=frontend-builder /app/frontend/.output ./.output
    COPY backend/.env ./

    # Expõe as portas de ambos os serviços
    EXPOSE 8080
    EXPOSE 3000

    # Comando padrão: executa o backend e o frontend juntos
    CMD sh -c "./server & node .output/server/index.mjs"