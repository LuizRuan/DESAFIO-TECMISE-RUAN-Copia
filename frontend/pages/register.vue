<!--
/// Projeto: Tecmise
/// Arquivo: pages/register.vue
/// Responsabilidade: Tela de cadastro de usuários com validação em tempo real e envio ao endpoint /register.
/// Dependências principais: Nuxt 3 (useSeoMeta, useHead), Vue 3 (reactive, computed), vue-router (useRouter), Fetch API.
/// Pontos de atenção: Endpoint de API deve existir; validação de e-mail restringe provedores; uso de fontes do Google; ver "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - Regex de e-mail, whitelist de provedores, tamanho mínimo de senha, e construção do endpoint da API.
///
/// ============ Tipos & Interfaces ============
/// - Tipagem implícita via <script setup lang="ts"> (uso de keyof sobre objetos reativos).
///
/// ============ Variáveis de Módulo ============
/// - Objetos reativos: state, errors, touched, ui; utilitários showErr com getters.
///
/// ============ Funções Públicas ============
/// - onSubmit: handler de envio do formulário; responsável por validar, enviar e redirecionar.
///
/// ============ Funções Internas (helpers) ============
/// - setErr, touch, validações pontuais e helpers de UX (bloqueio de espaço).
///
/// ============ Inicialização/Bootstrap ============
/// - useSeoMeta/useHead aplicam metadados e fontes no carregamento.
-->

<template>
  <main class="center">
    <form
      class="card"
      @submit.prevent="onSubmit"
      novalidate
      aria-describedby="form-desc"
      autocomplete="off"
      data-lpignore="true"
      data-form-type="other"
    >
      <!-- Logo -->
      <img
        src="/ICON.png"
        alt="Logo Tecmise"
        class="logo-img"
        decoding="async"
        loading="eager"
        width="290"
        height="90"
      />

      <h2 id="form-title">Criar conta</h2>
      <p id="form-desc" class="sr-only">
        Preencha seu nome completo, e-mail e senha para criar a conta.
      </p>

      <!-- Nome completo -->
      <div class="field">
        <label class="sr-only" for="nome">Nome completo</label>
        <div class="input-wrap">
          <input
            id="nome"
            v-model.trim="state.nome"
            type="text"
            placeholder="Nome completo"
            autocomplete="off"
            autocapitalize="words"
            spellcheck="false"
            :aria-invalid="showErr.nome ? 'true' : 'false'"
            :aria-describedby="showErr.nome ? 'erro-nome' : undefined"
            @blur="touch('nome')"
            @input="touched.nome && validateNome()"
            :class="{ errorinput: showErr.nome }"
          />
        </div>
        <p v-if="showErr.nome" id="erro-nome" class="erro" aria-live="polite">
          {{ errors.nome }}
        </p>
      </div>

      <!-- E-mail -->
      <div class="field">
        <label class="sr-only" for="email">E-mail</label>
        <div class="input-wrap">
          <input
            id="email"
            v-model="state.email"
            type="email"
            placeholder="Digite seu e-mail"
            autocomplete="off"
            autocapitalize="off"
            spellcheck="false"
            :aria-invalid="showErr.email ? 'true' : 'false'"
            :aria-describedby="showErr.email ? 'erro-email' : undefined"
            @keydown.space.prevent="onEmailSpace"
            @blur="touch('email'); validateEmail()"
            @input="touched.email && validateEmail()"
            :class="{ errorinput: showErr.email }"
          />
        </div>
        <p v-if="showErr.email" id="erro-email" class="erro" aria-live="polite">
          {{ errors.email }}
        </p>
      </div>

      <!-- Senha -->
      <div class="field">
        <label class="sr-only" for="senha">Senha</label>
        <div class="input-wrap">
          <input
            id="senha"
            v-model="state.senha"
            :type="ui.mostrarSenha ? 'text' : 'password'"
            placeholder="Crie sua senha"
            autocomplete="new-password"
            :aria-invalid="showErr.senha ? 'true' : 'false'"
            :aria-describedby="showErr.senha ? 'erro-senha' : undefined"
            @keydown.space.prevent="onSenhaSpace"
            @blur="touch('senha'); validateSenha()"
            @input="touched.senha && validateSenha()"
            :class="{ errorinput: showErr.senha }"
          />
          <!-- Botão olho -->
          <button
            type="button"
            class="olho-btn"
            @click="ui.mostrarSenha = !ui.mostrarSenha"
            :aria-label="ui.mostrarSenha ? 'Ocultar senha' : 'Mostrar senha'"
            tabindex="-1"
          >
            <svg v-if="!ui.mostrarSenha" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <circle cx="12" cy="12" r="3" />
              <path d="M2.05 12C3.45 7.36 7.44 4 12 4s8.55 3.36 9.95 8c-1.4 4.64-5.39 8-9.95 8s-8.55-3.36-9.95-8z" />
            </svg>
            <svg v-else xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path d="M17.94 17.94A10.06 10.06 0 0 1 12 20c-4.56 0-8.55-3.36-9.95-8a10.11 10.11 0 0 1 1.67-2.95" />
              <path d="M6.12 6.12A10.05 10.05 0 0 1 12 4c4.56 0 8.55 3.36 9.95 8-.43 1.44-1.14 2.77-2.09 3.91" />
              <line x1="1" y1="1" x2="23" y2="23" />
              <circle cx="12" cy="12" r="3" />
            </svg>
          </button>
        </div>
        <p v-if="showErr.senha" id="erro-senha" class="erro" aria-live="polite">
          {{ errors.senha }}
        </p>
      </div>

      <!-- Confirmar senha -->
      <div class="field">
        <label class="sr-only" for="confirma">Confirmar senha</label>
        <div class="input-wrap">
          <input
            id="confirma"
            v-model="state.confirma"
            :type="ui.mostrarConfirma ? 'text' : 'password'"
            placeholder="Confirme sua senha"
            autocomplete="new-password"
            :aria-invalid="showErr.confirma ? 'true' : 'false'"
            :aria-describedby="showErr.confirma ? 'erro-confirma' : undefined"
            @keydown.space.prevent="onConfirmaSpace"
            @blur="touch('confirma'); validateConfirma()"
            @input="touched.confirma && validateConfirma()"
            :class="{ errorinput: showErr.confirma }"
          />
          <!-- Botão olho -->
          <button
            type="button"
            class="olho-btn"
            @click="ui.mostrarConfirma = !ui.mostrarConfirma"
            :aria-label="ui.mostrarConfirma ? 'Ocultar senha' : 'Mostrar senha'"
            tabindex="-1"
          >
            <svg v-if="!ui.mostrarConfirma" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <circle cx="12" cy="12" r="3" />
              <path d="M2.05 12C3.45 7.36 7.44 4 12 4s8.55 3.36 9.95 8c-1.4 4.64-5.39 8-9.95 8s-8.55-3.36-9.95-8z" />
            </svg>
            <svg v-else xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path d="M17.94 17.94A10.06 10.06 0 0 1 12 20c-4.56 0-8.55-3.36-9.95-8a10.11 10.11 0 0 1 1.67-2.95" />
              <path d="M6.12 6.12A10.05 10.05 0 0 1 12 4c4.56 0 8.55 3.36 9.95 8-.43 1.44-1.14 2.77-2.09 3.91" />
              <line x1="1" y1="1" x2="23" y2="23" />
              <circle cx="12" cy="12" r="3" />
            </svg>
          </button>
        </div>
        <p v-if="showErr.confirma" id="erro-confirma" class="erro" aria-live="polite">
          {{ errors.confirma }}
        </p>
      </div>

      <!-- CTA -->
      <button class="cta-btn" type="submit" :disabled="ui.loading" :aria-busy="ui.loading ? 'true' : 'false'">
        <span v-if="ui.loading">Cadastrando...</span>
        <span v-else>Cadastrar</span>
      </button>

      <!-- Sucesso -->
      <p v-if="ui.ok" class="ok" role="status" aria-live="polite">
        Cadastrado com sucesso! Redirecionando para o login…
      </p>

      <!-- Link login -->
      <p class="login-link">
        Já tem conta?
        <NuxtLink to="/login">Entrar</NuxtLink>
      </p>
    </form>
  </main>
</template>

<script setup lang="ts">
/**
 * ============================================================================
 * 📄 Register.vue — Cadastro de usuários
 * ============================================================================
 * - Valida inputs em tempo real (nome, email, senha, confirma).
 * - Envia dados para backend (`/register`).
 * - Exibe erros no campo correto (incluindo "E-mail já cadastrado").
 * - UX: progressivo, não trava enquanto digita.
 * - A11Y: aria-invalid, aria-describedby, aria-live.
 *
 * TODO: Avaliar i18n (textos fixos PT-BR) e coleta de consentimento (LGPD) se necessário.
 */
import { reactive, computed } from 'vue'
import { useRouter } from 'vue-router'

/** =========================
 * SEO / Fonte
 * ========================= */
useSeoMeta({
  title: 'Criar conta | Tecmise',
  description: 'Crie sua conta para acessar a plataforma Tecmise.'
})
useHead({
  link: [
    { rel: 'stylesheet', href: 'https://fonts.googleapis.com/css2?family=Poppins:wght@400;600;700&display=swap' }
  ]
})

/** =========================
 * Constantes
 * ========================= */
const EMAIL_REGEX = /^[\w.-]+@([\w-]+\.)+[\w-]{2,}$/i
const ALLOWED_PROVIDERS = ['gmail.com','icloud.com','hotmail.com','outlook.com','live.com','yahoo.com']
const MIN_PASSWORD = 8
const API_ENDPOINT = (import.meta.env?.VITE_API_BASE_URL || 'http://localhost:8080').replace(/\/$/, '') + '/register'

/** =========================
 * Estado
 * ========================= */
const state = reactive({ nome: '', email: '', senha: '', confirma: '' })
const errors = reactive({ nome: '', email: '', senha: '', confirma: '' })
const touched = reactive({ nome: false, email: false, senha: false, confirma: false })
const ui = reactive({ loading: false, ok: false, mostrarSenha: false, mostrarConfirma: false })

const showErr = reactive({
  get nome () { return touched.nome && !!errors.nome },
  get email () { return touched.email && !!errors.email },
  get senha () { return touched.senha && !!errors.senha },
  get confirma () { return touched.confirma && !!errors.confirma }
})

/** =========================
 * Helpers
 * ========================= */

/**
 * Define uma mensagem de erro para a chave informada.
 *
 * @param {keyof typeof errors} k - Campo de erro alvo.
 * @param {string} [msg=''] - Mensagem de erro (string vazia limpa o erro).
 * @returns {void}
 * @example
 * setErr('email', 'E-mail inválido.')
 */
function setErr (k: keyof typeof errors, msg = '') { errors[k] = msg as never }

/**
 * Marca o campo como "tocado" (interagido) para controlar exibição de erros.
 *
 * @param {keyof typeof touched} k - Campo a ser marcado.
 * @returns {void}
 * @example
 * touch('email')
 */
function touch (k: keyof typeof touched) { touched[k] = true as never }

/** =========================
 * Validações
 * ========================= */

/**
 * Valida o campo "nome".
 * - Regras: vazio → sem erro (adiado para submit); < 2 chars → erro.
 * @returns {void}
 */
function validateNome () {
  const v = state.nome.trim()
  if (!v) return setErr('nome', '')
  setErr('nome', v.length < 2 ? 'Informe seu nome completo.' : '')
}

/**
 * Valida o campo "email".
 * - Regras: vazio → sem erro (adiado); espaços proibidos; regex básica; domínio precisa estar whitelisted.
 * @returns {void}
 */
function validateEmail () {
  const v = state.email
  if (!v) return setErr('email', '')
  if (/\s/.test(v)) return setErr('email', 'O e-mail não pode conter espaços.')
  if (!EMAIL_REGEX.test(v)) return setErr('email', 'Digite um e-mail válido.')
  const domain = v.split('@')[1]?.toLowerCase() || ''
  if (!ALLOWED_PROVIDERS.includes(domain)) return setErr('email', 'Digite um e-mail válido.')
  setErr('email', '')
}

/**
 * Valida o campo "senha".
 * - Regras: vazio → sem erro (adiado); sem espaços; mínimo de caracteres.
 * @returns {void}
 */
function validateSenha () {
  const v = state.senha
  if (!v) return setErr('senha', '')
  if (/\s/.test(v)) return setErr('senha', 'A senha não pode conter espaços.')
  setErr('senha', v.length < MIN_PASSWORD ? `A senha deve ter no mínimo ${MIN_PASSWORD} caracteres.` : '')
}

/**
 * Valida o campo "confirma" (confirmação de senha).
 * - Regras: vazio → sem erro (adiado); sem espaços; deve ser igual à senha.
 * @returns {void}
 */
function validateConfirma () {
  const v = state.confirma
  if (!v) return setErr('confirma', '')
  if (/\s/.test(v)) return setErr('confirma', 'A senha não pode conter espaços.')
  setErr('confirma', v !== state.senha ? 'As senhas não conferem.' : '')
}

/**
 * Executa todas as validações (nome, email, senha, confirma).
 * @returns {void}
 */
function validateAll () {
  validateNome(); validateEmail(); validateSenha(); validateConfirma()
}

/**
 * Marca campos obrigatórios que estão vazios durante o submit.
 * @returns {void}
 */
function validateRequiredOnSubmit () {
  if (!state.nome.trim()) setErr('nome', 'O nome é obrigatório.')
  if (!state.email) setErr('email', 'O e-mail é obrigatório.')
  if (!state.senha) setErr('senha', 'A senha é obrigatória.')
  if (!state.confirma) setErr('confirma', 'Confirme sua senha.')
}

/**
 * Flag computada de validade global do formulário.
 * @returns {boolean} true quando não há mensagens de erro ativas.
 */
const isValid = computed(() => !errors.nome && !errors.email && !errors.senha && !errors.confirma)

/** =========================
 * UX Helpers (bloqueia espaços)
 * ========================= */

/**
 * Sinaliza erro de espaço no e-mail ao pressionar space.
 * @returns {void}
 */
function onEmailSpace () { touch('email'); setErr('email', 'O e-mail não pode conter espaços.') }

/**
 * Sinaliza erro de espaço na senha ao pressionar space.
 * @returns {void}
 */
function onSenhaSpace () { touch('senha'); setErr('senha', 'A senha não pode conter espaços.') }

/**
 * Sinaliza erro de espaço na confirmação ao pressionar space.
 * @returns {void}
 */
function onConfirmaSpace () { touch('confirma'); setErr('confirma', 'A senha não pode conter espaços.') }

/** =========================
 * Submit
 * ========================= */

/**
 * Manipulador de envio do formulário.
 *
 * Fluxo:
 * 1) Marca campos como "tocados" e executa validações.
 * 2) Impede envio se inválido.
 * 3) Chama o endpoint POST `${API_ENDPOINT}` com payload { nome, email, senha }.
 * 4) Trata respostas de erro: 409/duplicado → erro no e-mail; mensagens específicas por campo.
 * 5) Em sucesso: limpa estado, mostra confirmação e agenda redirecionamento para `/login`.
 *
 * Efeitos colaterais:
 * - Atualiza `ui.loading`, `ui.ok`; altera `state/errors/touched`; redireciona via router.
 *
 * Exceções:
 * - Em falha de rede, define erro geral no e-mail (feedback único no formulário).
 *
 * Observações:
 * - Redirecionamento em 900ms (UX de confirmação).
 * - `fetch` usa o `API_ENDPOINT` derivado do env `VITE_API_BASE_URL`.
 */
const router = useRouter()
async function onSubmit () {
  touch('nome'); touch('email'); touch('senha'); touch('confirma')
  validateAll(); validateRequiredOnSubmit()
  if (!isValid.value) return

  ui.loading = true; ui.ok = false
  try {
    const res = await fetch(API_ENDPOINT, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ nome: state.nome.trim(), email: state.email, senha: state.senha })
    })

    if (!res.ok) {
      let msg = ''
      try { msg = (await res.json()).error || '' } catch { msg = await res.text().catch(() => '') }
      const lower = msg.toLowerCase()
      if (res.status === 409 || /email|e-mail|cadastr/.test(lower)) {
        touched.email = true; return setErr('email', msg || 'E-mail já cadastrado.')
      }
      if (/nome/.test(lower)) { touched.nome = true; return setErr('nome', msg || 'Nome inválido.') }
      touched.email = true; return setErr('email', msg || 'Erro ao cadastrar.')
    }

    // sucesso
    state.nome = state.email = state.senha = state.confirma = ''
    Object.keys(errors).forEach(k => (errors as any)[k] = '')
    Object.keys(touched).forEach(k => (touched as any)[k] = false)
    ui.ok = true
    setTimeout(() => router.push('/login'), 900)
  } catch {
    touched.email = true; setErr('email', 'Falha de conexão. Tente novamente.')
  } finally {
    ui.loading = false
  }
}
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — Register.vue (organizado e documentado)
   -----------------------------------------------------------------------------
   Reorganização visual do CSS original com seções, comentários e indentação
   consistente. Nenhuma regra/valor foi alterado; apenas formatação e docs.

   Seções:
   1) Layout de Fundo
   2) Card do Formulário
   3) Animações (fade-in do card)
   4) Mídia & Títulos
   5) Estrutura de Campos
   6) Inputs (base, placeholder, foco, erro)
   7) Botão "Olho" (mostrar/ocultar senha)
   8) CTA "Cadastrar" (+ animação de brilho)
   9) Estados de UI (disabled/ok)
   10) Links Auxiliares (login)
   11) Acessibilidade: sr-only
   12) Preferências: Reduced Motion
   13) Noscript
   ========================================================================== */

/* /// ============ 1) Layout de Fundo ============ */
/* Container da página com centralização e gradiente de fundo */
.center {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(135deg, #233e6b 70%, #2479cc 100%);
  font-family: 'Poppins', system-ui, -apple-system, Segoe UI, Roboto, Arial, sans-serif;

  /* Evita "pulo" de layout quando a barra de rolagem aparece/desaparece */
  scrollbar-gutter: stable both-edges;
}

/* /// ============ 2) Card do Formulário ============ */
/* Cartão central onde ficam os campos e CTAs */
.card {
  background: rgba(35, 55, 110, .97);
  border-radius: 24px;
  box-shadow: 0 8px 36px #17366a34;
  width: 100%;
  max-width: 540px;
  padding: 2.6rem 2.6rem 2.2rem;
  text-align: center;
  animation: fadein .7s;

  display: flex;
  flex-direction: column;
  align-items: center;
}

/* /// ============ 3) Animações (definições) ============ */
/* Animação de entrada suave do card */
@keyframes fadein {
  from { opacity: 0; transform: translateY(40px); }
  to   { opacity: 1; transform: translateY(0); }
}

/* /// ============ 4) Mídia & Títulos ============ */
/* Logo do topo (mantém proporção/nitidez e evita arrasto acidental) */
.logo-img {
  width: 290px;
  height: auto;
  display: block;
  user-select: none;
  -webkit-user-drag: none;
}

/* Headline da tela de cadastro */
h2 {
  color: #fff;
  font-weight: 700;
  margin: 8px 0 18px;
  letter-spacing: .2px;
}

/* /// ============ 5) Estrutura de Campos ============ */
/* Container de cada campo (input + erro) */
.field {
  width: 100%;
  margin-bottom: 8px;
}

/* Wrapper para posicionamento relativo (ex.: botão olho) */
.input-wrap {
  position: relative;
  display: block;
  height: 48px;
}

/* /// ============ 6) Inputs (base, placeholder, foco, erro) ============ */
/* Estilo base dos inputs (e-mail, senha e confirma) */
input {
  width: 100%;
  height: 100%;
  box-sizing: border-box;
  padding: 0 44px 0 16px;
  border-radius: 14px;
  border: 1.6px solid #2a4770;
  background: #26456f;
  color: #f7faff;
  font-size: 1.05rem;
  outline: none;
  transition:
    border .18s,
    background .18s,
    box-shadow .18s;
}

/* Placeholder com contraste adequado para o tema escuro do input */
input::placeholder {
  color: #ffffff;
  opacity: .8;
}

/* Foco visível para teclado / navegação */
input:focus {
  border-color: #3cc1ff;
  background: #2b5488;
  box-shadow: 0 0 0 3px rgba(60, 193, 255, .18);
}

/* Estado de erro aplicado condicionalmente pela classe */
.errorinput {
  border-color: #ff6b6b !important;
  background: #3a1f1f !important;
}

/* Texto de erro sob o campo */
.erro {
  margin: 6px 0 0;
  line-height: 1.1;
  font-size: .90rem;
  color: #ff6b6b;
  text-align: left;
}

/* /// ============ 7) Botão "Olho" (mostrar/ocultar senha) ============ */
/* Botão circular posicionado dentro do input (lado direito) */
.olho-btn {
  position: absolute;
  top: 50%;
  right: 12px;
  transform: translateY(-50%);
  width: 36px;
  height: 36px;
  display: flex;
  align-items: center;
  justify-content: center;
  border: none;
  background: transparent;
  cursor: pointer;
  border-radius: 50%;
  transition: background .15s;
}

/* Realce suave no hover (não interfere em foco de teclado) */
.olho-btn:hover {
  background: rgba(60, 193, 255, .15);
}

/* Ícone SVG do "olho" (apenas stroke) */
.olho-btn svg {
  width: 22px;
  height: 22px;
  fill: none;
  stroke: #36c0ff;
  stroke-width: 2;
  stroke-linecap: round;
  stroke-linejoin: round;
}

/* /// ============ 8) CTA "Cadastrar" ============ */
/* Botão principal com gradiente e efeito de brilho */
.cta-btn {
  width: 100%;
  padding: .95rem 0;
  margin-top: 6px;
  border: none;
  border-radius: 12px;
  font-weight: 700;
  font-size: 1.08rem;
  color: #fff;
  background: linear-gradient(90deg, #33aaff 30%, #256cbb 100%);
  box-shadow: 0 3px 14px rgba(13, 51, 94, .35);
  cursor: pointer;

  position: relative;
  overflow: hidden;

  transition:
    transform .15s,
    box-shadow .15s;
}

/* Pseudo-elemento: "fita" de brilho transversal */
.cta-btn::after {
  content: "";
  position: absolute;
  top: -120%;
  left: -30%;
  width: 60%;
  height: 300%;
  background: linear-gradient(
    115deg,
    rgba(255, 255, 255, .0) 10%,
    rgba(255, 255, 255, .55) 45%,
    rgba(255, 255, 255, .0) 70%
  );
  transform: rotate(25deg) translateX(-120%);
}

/* Elevação no hover + anima o brilho */
.cta-btn:hover {
  transform: translateY(-1px);
  box-shadow: 0 8px 26px rgba(10, 53, 95, .45);
}

.cta-btn:hover::after {
  animation: shine .9s ease-out;
}

/* Animação da "fita" de brilho */
@keyframes shine {
  to { transform: rotate(25deg) translateX(240%); }
}

/* /// ============ 9) Estados de UI ============ */
/* Aparência do CTA enquanto desabilitado (loading) */
.cta-btn:disabled {
  opacity: .7;
  cursor: wait;
}

/* Mensagem de sucesso (após cadastrar) */
.ok {
  color: #1edd9d;
  font-size: 1rem;
  margin-top: 10px;
}

/* /// ============ 10) Links Auxiliares (login) ============ */
/* Texto/links para página de login */
.login-link {
  margin-top: 18px;
  font-size: 1.02rem;
  color: #e7f3ff;
}

.login-link a {
  color: #40dbff;
  text-decoration: underline;
}

.login-link a:hover {
  color: #fff;
  text-shadow: 0 0 8px rgba(64, 219, 255, .6);
}

/* /// ============ 11) Acessibilidade: esconder apenas visualmente ============ */
/* Útil para rótulos e descrições lidas por leitores de tela */
.sr-only {
  position: absolute !important;
  height: 1px;
  width: 1px;
  overflow: hidden;
  clip: rect(1px, 1px, 1px, 1px);
  white-space: nowrap;
}

/* /// ============ 12) Preferências do Usuário: menos movimento ============ */
/* Remove animações e transições que poderiam causar desconforto */
@media (prefers-reduced-motion: reduce) {
  .card { animation: none; }
  .cta-btn:hover { transform: none; box-shadow: 0 3px 14px rgba(13, 51, 94, .35); }
  .cta-btn:hover::after { animation: none; }
}

/* /// ============ 13) Noscript ============ */
/* Mensagem de fallback (quando JS está desativado) */
.noscript {
  margin-top: 10px;
  color: #e9f1ff;
  opacity: .85;
}
</style>