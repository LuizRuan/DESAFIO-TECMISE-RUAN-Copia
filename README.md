# ⚡ Tecmise — Sistema de Gestão Escolar (Full Stack via Docker)

O **Tecmise** é uma aplicação completa de **gestão escolar**, desenvolvida em **Go (Golang)**, **Vue 3 + Nuxt.js** e **PostgreSQL**, totalmente integrada e executada via **Docker Compose**.

---

## 🧩 Visão Geral

| Serviço | Descrição | Porta |
|----------|------------|-------|
| 🐘 **tecmise-db** | Banco de dados PostgreSQL 16 | 5432 |
| ⚙️ **tecmise-backend** | API REST em Go (autenticação, CRUD, integração) | 8080 |
| 💻 **tecmise-frontend** | Interface web Nuxt 3 + Vue 3 | 3000 |

O projeto foi projetado para rodar **com um único comando**, sem necessidade de configurar manualmente ambiente Go, Node ou banco local.

---

## 🚀 Executando o Projeto com Docker

### 📋 Pré-requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) instalado e rodando  
- Portas **3000**, **8080** e **5432** livres

---

### ▶️ 1. Clonar o repositório

```bash
git clone https://github.com/seu-usuario/tecmise.git
cd tecmise
▶️ 2. Subir os containers
bash
Copiar código
docker-compose up --build
O parâmetro --build garante que todas as imagens sejam atualizadas (frontend, backend e banco).

▶️ 3. Acessar os serviços
Frontend: http://localhost:3000

Backend: http://localhost:8080

Banco (PostgreSQL): localhost:5432

Usuário: admin

Senha: admin

Banco: tecmise

🧱 Estrutura dos containers
Container	Função	Imagem base
tecmise-db	Armazena dados (PostgreSQL 16)	postgres:16
tecmise-backend	API em Go com CRUDs e autenticação	golang:1.24.5-alpine
tecmise-frontend	Interface web Nuxt + Vue	node:22.17.1-alpine

🗃️ Banco de Dados (schema.sql)
O banco é criado automaticamente pelo volume ./data.
Caso precise recriar do zero, use o arquivo backend/schema.sql que contém todas as tabelas principais:

sql
Copiar código
CREATE TABLE IF NOT EXISTS usuarios (
  id SERIAL PRIMARY KEY,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(200) UNIQUE NOT NULL,
  senha_hash VARCHAR(300) NOT NULL,
  foto_url TEXT,
  tutorial_visto BOOLEAN DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS anos (
  id SERIAL PRIMARY KEY,
  nome VARCHAR(120) NOT NULL,
  usuario_id INTEGER REFERENCES usuarios(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS estudantes (
  id SERIAL PRIMARY KEY,
  nome VARCHAR(120) NOT NULL,
  cpf VARCHAR(14),
  email VARCHAR(200),
  data_nascimento DATE,
  telefone VARCHAR(32),
  foto_url TEXT,
  ano_id INTEGER REFERENCES anos(id) ON DELETE CASCADE,
  turma_id INTEGER DEFAULT 0,
  usuario_id INTEGER REFERENCES usuarios(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS fotos_perfil (
  id SERIAL PRIMARY KEY,
  usuario_id INTEGER REFERENCES usuarios(id) ON DELETE CASCADE,
  url TEXT NOT NULL
);
🧩 Estrutura do Projeto
graphql
Copiar código
.
├── backend/                  # API em Go
│   ├── handler/              # Rotas e controladores
│   ├── model/                # Estruturas e repositórios
│   ├── middleware/           # CORS e validação
│   ├── schema.sql            # Criação das tabelas
│   ├── Dockerfile            # Build da API
│   └── main.go
│
├── frontend/                 # Interface web (Nuxt 3)
│   ├── components/           # Componentes Vue 3
│   ├── pages/                # Páginas da aplicação
│   ├── Dockerfile            # Build do frontend
│   └── package.json
│
├── data/                     # Volume do PostgreSQL
├── docker-compose.yml        # Orquestração dos serviços
└── README.md
🧰 Comandos Úteis
Ver logs de um serviço específico
bash
Copiar código
docker logs -f tecmise-backend
Acessar o banco via terminal
bash
Copiar código
docker exec -it tecmise-db psql -U admin -d tecmise
Derrubar tudo e remover volumes
bash
Copiar código
docker-compose down -v
Recriar containers do zero
bash
Copiar código
docker-compose up --build --force-recreate
🧠 Funcionalidades Principais
Autenticação e cadastro de usuários

CRUD de estudantes, anos e turmas

Upload de fotos (usuário e estudante)

Busca e filtros dinâmicos

Painel de perfil com edição de dados

Interface 100% responsiva

Validação frontend + backend

Exclusão em cascata no banco

🔧 Solução de Problemas Comuns
Erro	Solução
relation "usuarios" does not exist	O banco foi iniciado sem schema. Execute o comando SQL do arquivo schema.sql dentro do container.
column "tutorial_visto" does not exist	Adicione manualmente a coluna: ALTER TABLE usuarios ADD COLUMN tutorial_visto BOOLEAN DEFAULT FALSE;
relation "anos" does not exist	Rode novamente docker-compose down -v && docker-compose up --build para recriar o banco.

📄 Licença
Projeto licenciado sob a MIT License.
Sinta-se livre para usar, modificar e distribuir.

👤 Autor
Desenvolvido por Luiz Ruan
🌐 LinkedIn

✨ Tecmise — Gestão escolar mais conectada, moderna e eficiente.

yaml
Copiar código

---

esse README é **100% baseado em Docker**, sem nenhuma menção a rodar Node ou Go fora do container.  
quer que eu adicione também uma seção “📦 Deploy em produção (Docker Compose + servidor remoto)” explicando como s