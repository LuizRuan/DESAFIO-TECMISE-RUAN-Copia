-- ================================================================
-- 📦 TECMISE — Estrutura Inicial do Banco de Dados
-- ================================================================
-- Este script cria as tabelas base do sistema TecMise:
--   - usuarios   → controle de autenticação e perfil
--   - anos       → estrutura de anos e turmas
--   - estudantes → cadastro detalhado dos alunos
--
-- Executado automaticamente pelo Docker via /docker-entrypoint-initdb.d
-- ================================================================


-- ===========================
-- 🧑‍💻 Tabela: usuarios
-- ===========================
CREATE TABLE IF NOT EXISTS usuarios (
    id SERIAL PRIMARY KEY,                          -- Identificador único
    nome VARCHAR(100),                              -- Nome do usuário
    email VARCHAR(200) NOT NULL UNIQUE,             -- E-mail único (login)
    senha_hash VARCHAR(300) NOT NULL,               -- Senha criptografada
    foto_url TEXT,                                  -- Foto de perfil
    tutorial_visto BOOLEAN DEFAULT FALSE,           -- Se já viu o tutorial
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP   -- Data de criação
);

CREATE INDEX IF NOT EXISTS idx_usuarios_email ON usuarios(email);


-- ===========================
-- 🏫 Tabela: anos
-- ===========================
CREATE TABLE IF NOT EXISTS anos (
    id SERIAL PRIMARY KEY,                          -- Identificador único do ano/turma
    nome VARCHAR(120) NOT NULL,                     -- Ex: "3º Ano A Manhã"
    usuario_id INTEGER REFERENCES usuarios(id) ON DELETE SET NULL, -- Usuário criador
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP   -- Data de criação
);

CREATE INDEX IF NOT EXISTS idx_anos_nome ON anos(nome);


-- ===========================
-- 🎓 Tabela: estudantes
-- ===========================
CREATE TABLE IF NOT EXISTS estudantes (
    id SERIAL PRIMARY KEY,                          -- Identificador único
    nome VARCHAR(120) NOT NULL,                     -- Nome completo
    cpf VARCHAR(14) UNIQUE,                         -- CPF do estudante
    email VARCHAR(200),                             -- E-mail de contato
    data_nascimento DATE,                           -- Data de nascimento
    telefone VARCHAR(32),                           -- Telefone de contato
    foto_url TEXT,                                  -- URL da foto
    ano_id INTEGER REFERENCES anos(id) ON DELETE SET NULL,        -- Relacionamento com anos
    turma_id INTEGER,                               -- Relacionamento futuro (turmas)
    usuario_id INTEGER REFERENCES usuarios(id) ON DELETE SET NULL,-- Usuário que cadastrou
    criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP   -- Data de criação
);

CREATE INDEX IF NOT EXISTS idx_estudantes_cpf ON estudantes(cpf);
CREATE INDEX IF NOT EXISTS idx_estudantes_ano ON estudantes(ano_id);
CREATE INDEX IF NOT EXISTS idx_estudantes_turma ON estudantes(turma_id);
