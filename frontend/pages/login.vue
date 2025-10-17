<!--
/// Projeto: Tecmise
/// Arquivo: pages/login.vue
/// Responsabilidade: Tela de autenticação (e-mail/senha) e login social com Google (GIS, modo popup).
/// Dependências principais: vue, vue-router, #app (useRuntimeConfig), Google Identity Services (GSI), Fetch API.
/// Pontos de atenção:
/// - Bloqueio de domínios de e-mail (ALLOWED_PROVIDERS) restringe provedores não listados (comportamento intencional?).
/// - googleLoading pode permanecer ativo se o usuário fechar a popup sem callback do GIS (ausência de handler de cancelamento).
/// - Script do GIS é injetado dinamicamente; remounts podem injetar mais de uma vez (avaliar idempotência/caching).
/// - Fontes e script externos exigem CSP adequada (fonts.googleapis.com, accounts.google.com).
/// - E-mail é enviado na query ao redirecionar (/dashboard?email=...), potencial exposição em logs/URLs.
/// - Validações (e-mail/senha) silenciam espaços e limitam provedores; mensagens genéricas podem confundir usuário.
/// - Botão oficial do Google é renderizado oculto e acionado por botão custom; depende de estrutura interna do GIS.
/// - autocomplete="off" e atributos não padrão podem impactar gerenciadores de senhas (comportamento desejado?).
-->

<!--
Projeto: Tecmise
Tela de Login com:
- E-mail/senha
- Login com Google (GIS) — popup (evita FedCM/AbortError)
- GOOGLE_CLIENT_ID vem de NUXT_PUBLIC_GOOGLE_CLIENT_ID (frontend/.env)

Melhorias:
- Botão "Entrar" idêntico ao register.vue (mesmo CSS/efeitos)
- Botão "Fazer Login com o Google" azul custom; aciona o botão oficial (renderizado oculto)
-->

<template>
  <!-- /// ============ Formulário de Login (Template) ============ -->
  <div class="center">
    <form class="card" @submit.prevent="login" novalidate autocomplete="off" data-lpignore="true">
      <img src="/ICON.png" alt="Logo Tecmise" class="logo-img" />
      <h2>Login</h2>

      <!-- E-mail -->
      <div class="field">
        <div class="input-wrap">
          <input
            v-model="email"
            type="text"
            placeholder="Digite seu e-mail"
            :class="{ errorinput: !!emailErro }"
            @focus="clearErro('email')"
            @input="onEmailInput"
            @paste.prevent="onEmailPaste"
            @keydown.space.prevent
            autocomplete="off"
            spellcheck="false"
            aria-label="E-mail"
          />
        </div>
        <p v-if="emailErro" class="erro">{{ emailErro }}</p>
      </div>

      <!-- Senha -->
      <div class="field senha-group">
        <div class="input-wrap">
          <input
            v-model="senha"
            :type="mostrarSenha ? 'text' : 'password'"
            placeholder="Digite sua senha"
            :class="{ errorinput: !!senhaErro }"
            @focus="clearErro('senha')"
            @input="onSenhaInput"
            @paste.prevent="onSenhaPaste"
            @keydown.space.prevent
            autocomplete="off"
            spellcheck="false"
            aria-label="Senha"
          />
          <button
            type="button"
            class="olho-btn"
            @click="mostrarSenha = !mostrarSenha"
            :aria-label="mostrarSenha ? 'Ocultar senha' : 'Mostrar senha'"
            tabindex="-1"
          >
            <svg v-if="!mostrarSenha" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <circle cx="12" cy="12" r="3"/>
              <path d="M2.05 12C3.45 7.36 7.44 4 12 4s8.55 3.36 9.95 8c-1.4 4.64-5.39 8-9.95 8s-8.55-3.36-9.95-8z"/>
            </svg>
            <svg v-else xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
              <path d="M17.94 17.94A10.06 10.06 0 0 1 12 20c-4.56 0-8.55-3.36-9.95-8a10.11 10.11 0 0 1 1.67-2.95"/>
              <path d="M6.12 6.12A10.05 10.05 0 0 1 12 4c4.56 0 8.55 3.36 9.95 8-.43 1.44-1.14 2.77-2.09 3.91"/>
              <line x1="1" y1="1" x2="23" y2="23"/>
              <circle cx="12" cy="12" r="3"/>
            </svg>
          </button>
        </div>
        <p v-if="senhaErro" class="erro">{{ senhaErro }}</p>
      </div>

      <!-- CTA "Entrar" - idêntico ao register.vue -->
      <button class="cta-btn" type="submit" :disabled="loading || googleLoading" :aria-busy="loading ? 'true' : 'false'">
        <span v-if="loading">Entrando...</span>
        <span v-else>Entrar</span>
      </button>

      <div class="divider"><span>ou</span></div>

      <!-- Google -->
      <div class="social-wrap">
        <!-- Botão oficial oculto (GIS) -->
        <div ref="googleHiddenRef" class="google-hidden-host" aria-hidden="true"></div>

        <!-- Botão custom azul que dispara o oficial -->
        <button
          type="button"
          class="google-cta"
          :disabled="googleLoading"
          @click="onClickGoogleCustom"
          :aria-busy="googleLoading ? 'true' : 'false'"
        >
          <span class="g-logo" aria-hidden="true">
            <svg viewBox="0 0 48 48" width="20" height="20" xmlns="http://www.w3.org/2000/svg">
              <path fill="#FFC107" d="M43.611 20.083H42V20H24v8h11.303C33.59 31.657 29.236 35 24 35c-6.075 0-11-4.925-11-11s4.925-11 11-11c2.803 0 5.357 1.059 7.293 2.793l5.657-5.657C33.64 6.053 28.999 4 24 4 12.954 4 4 12.954 4 24s8.954 20 20 20 20-8.954 20-20c0-1.341-.138-2.651-.389-3.917z"/>
              <path fill="#FF3D00" d="M6.306 14.691l6.571 4.819C14.31 16.548 18.82 13 24 13c2.803 0 5.357 1.059 7.293 2.793l5.657-5.657C33.64 6.053 28.999 4 24 4 16.318 4 9.676 8.337 6.306 14.691z"/>
              <path fill="#4CAF50" d="M24 44c5.159 0 9.827-1.977 13.385-5.207l-6.176-5.215C29.236 35 24.925 37 20 37c-5.2 0-9.63-3.315-11.223-7.946l-6.57 5.06C5.55 39.66 14.06 44 24 44z"/>
              <path fill="#1976D2" d="M43.611 20.083H42V20H24v8h11.303c-1.507 3.087-4.918 5.5-9.303 5.5-5.2 0-9.63-3.315-11.223-7.946l-6.57 5.06C9.05 39.66 17.56 44 27 44c9.941 0 18-8.059 18-18 0-1.341-.138-2.651-.389-3.917z"/>
            </svg>
          </span>
          <span v-if="googleLoading">Conectando…</span>
          <span v-else>Fazer Login com o Google</span>
        </button>

        <p v-if="googleErro" class="erro center-erro">{{ googleErro }}</p>
      </div>

      <p v-if="ok" class="ok">Login realizado! Redirecionando...</p>

      <p class="register-link">
        Não tem conta?
        <NuxtLink to="/register">Cadastre-se</NuxtLink>
      </p>
    </form>
  </div>
</template>

<script setup>
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useRuntimeConfig } from '#app'

const router = useRouter()
const cfg = useRuntimeConfig()

// /// ============ Configurações & Constantes ============

/**
 * Base URL do backend e Client ID do Google.
 * - API_BASE: origem dos endpoints de autenticação.
 * - GOOGLE_CLIENT_ID: NUXT_PUBLIC_GOOGLE_CLIENT_ID -> runtimeConfig.public.GOOGLE_CLIENT_ID.
 * Observação: valores vêm de variáveis públicas do Nuxt; garantir .env e nuxt.config corretos.
 */
const API_BASE = cfg.public?.API_BASE || 'http://localhost:8080'
const GOOGLE_CLIENT_ID = String(cfg.public?.GOOGLE_CLIENT_ID || '')

// /// ============ Variáveis de Módulo (Estado/UI) ============

/**
 * Estados reativos da tela de login.
 * email/senha: entradas do usuário.
 * mostrarSenha: alterna visibilidade do campo de senha.
 * loading: estado de envio do login tradicional.
 * ok: feedback de sucesso (curto).
 * emailErro/senhaErro: mensagens de validação por campo.
 */
const email = ref('')
const senha = ref('')
const mostrarSenha = ref(false)
const loading = ref(false)
const ok = ref(false)
const emailErro = ref('')
const senhaErro = ref('')

/**
 * Estados do Google Identity Services (GIS).
 * googleHiddenRef: host oculto do botão oficial.
 * googleLoading: feedback de carregamento/ação do fluxo Google.
 * googleErro: mensagens de erro do fluxo Google.
 */
const googleHiddenRef = ref(null) // container oculto do botão oficial
const googleLoading = ref(false)
const googleErro = ref('')

/**
 * Lista explícita de domínios permitidos para login tradicional.
 * Nota: restringe provedores não listados. Avaliar necessidade de parametrização.
 */
const ALLOWED_PROVIDERS = [
  'gmail.com', 'hotmail.com', 'outlook.com', 'live.com',
  'icloud.com', 'yahoo.com', 'proton.me'
]

// /// ============ Inicialização/Bootstrap ============

/**
 * onMounted
 * - Injeta fonte Montserrat.
 * - Verifica GOOGLE_CLIENT_ID e inicializa GIS em modo popup.
 * Side effects: manipula <head> (link/script), atualiza estados googleErro/googleLoading.
 * Erros: exibe mensagens amigáveis sem lançar exceções.
 */
onMounted(() => {
  const link = document.createElement('link')
  link.href = 'https://fonts.googleapis.com/css2?family=Montserrat:wght@400;600;700&display=swap'
  link.rel = 'stylesheet'
  document.head.appendChild(link)

  if (!GOOGLE_CLIENT_ID) {
    googleErro.value = 'GOOGLE_CLIENT_ID ausente. Defina NUXT_PUBLIC_GOOGLE_CLIENT_ID no .env do frontend.'
    return
  }
  initGoogle()
})

// /// ============ Funções Internas (helpers) ============

/**
 * initGoogle()
 * Carrega o script do Google Identity Services (GSI) e executa setupGoogle() quando disponível.
 * - Usa modo popup para evitar FedCM e AbortError.
 * Efeitos colaterais: injeta <script> no head, manipula googleErro/googleLoading.
 * Observação: se a página montar múltiplas vezes, o script pode ser injetado repetidamente.
 * Exemplo:
 *   initGoogle()
 */
function initGoogle() {
  if (typeof window !== 'undefined' && window?.google?.accounts?.id) {
    setupGoogle()
    return
  }
  googleLoading.value = false
  googleErro.value = ''
  const s = document.createElement('script')
  s.src = 'https://accounts.google.com/gsi/client'
  s.async = true
  s.defer = true
  s.onload = setupGoogle
  s.onerror = () => {
    googleLoading.value = false
    googleErro.value = 'Não foi possível carregar o Google. Verifique conexão/bloqueadores.'
  }
  document.head.appendChild(s)
}

/**
 * setupGoogle()
 * Inicializa o cliente GSI em modo 'popup' e renderiza o botão oficial em um host oculto.
 * - use_fedcm_for_prompt: false (evita FedCM).
 * - O botão oficial renderizado é acionado pelo botão custom (google-cta).
 * Erros: captura exceções de inicialização e exibe googleErro.
 */
function setupGoogle() {
  try {
    // Força POPUP e desativa FedCM
    window.google.accounts.id.initialize({
      client_id: GOOGLE_CLIENT_ID,
      callback: handleGoogleCredential,
      ux_mode: 'popup',
      auto_select: false,
      cancel_on_tap_outside: true,
      use_fedcm_for_prompt: false
    })

    // Renderiza o botão oficial do Google num host oculto.
    // Depois, nosso botão custom azul chama o click deste botão.
    if (googleHiddenRef.value) {
      window.google.accounts.id.renderButton(googleHiddenRef.value, {
        type: 'standard',
        theme: 'outline',
        size: 'large',
        width: '320',
        shape: 'rectangular',
        text: 'signin_with',
        logo_alignment: 'left'
      })
    }
  } catch (e) {
    console.error('GIS setup error:', e)
    googleLoading.value = false
    googleErro.value = 'Falha ao inicializar o Google. Confira Client ID e Origens autorizadas.'
  }
}

/**
 * onClickGoogleCustom()
 * Localiza o elemento clicável do botão oficial dentro do host oculto e dispara o click.
 * Efeitos: define googleLoading=true até que o callback de credencial seja processado.
 * Risco: se o usuário fechar a popup sem callback, googleLoading pode permanecer true.
 * Exemplo:
 *   onClickGoogleCustom()
 */
function onClickGoogleCustom() {
  // procura um botão real dentro do host oculto e dispara o click
  try {
    const host = googleHiddenRef.value
    const realBtn = host && host.querySelector('div[role="button"], span[role="button"], button')
    if (realBtn) {
      googleLoading.value = true
      realBtn.click()
    } else {
      googleErro.value = 'Botão do Google não inicializado.'
    }
  } catch {
    googleErro.value = 'Falha ao acionar o Google.'
  }
}

/**
 * handleGoogleCredential(response: any): Promise<void>
 * Callback do GSI contendo o ID token (JWT) do usuário.
 * Fluxo:
 *  - Extrai credential/idToken.
 *  - POST para `${API_BASE}/login/google` com { idToken }.
 *  - Em sucesso (id, nome, email): exibe ok e redireciona para /dashboard com query.
 *  - Em falha: popula googleErro.
 * Efeitos: googleLoading, googleErro, ok e navegação por router.push.
 * Exemplo:
 *   await handleGoogleCredential({ credential: 'eyJ...' })
 */
async function handleGoogleCredential(response) {
  const idToken = response?.credential || response?.idToken || response?.id_token
  if (!idToken) {
    googleErro.value = 'Resposta inválida do Google.'
    googleLoading.value = false
    return
  }
  googleErro.value = ''
  ok.value = false
  try {
    const res = await fetch(`${API_BASE}/login/google`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken })
    })
    const data = await res.json().catch(() => ({}))
    if (res.ok && data?.id && data?.nome && data?.email) {
      ok.value = true
      setTimeout(() => router.push({ path: '/dashboard', query: { email: data.email } }), 220)
    } else {
      googleErro.value = data?.error || 'Falha ao autenticar com Google.'
    }
  } catch {
    googleErro.value = 'Erro ao conectar com o servidor (Google).'
  } finally {
    googleLoading.value = false
  }
}

// /// ============ Entradas/Validações ============

/**
 * onEmailInput(e: InputEvent)
 * - Remove espaços inline e valida formato/domínio permitido.
 * - Atualiza emailErro em caso de inconsistências.
 * Exemplo:
 *   <input @input="onEmailInput" />
 */
function onEmailInput(e) {
  const raw = String(e.target.value || '')
  if (/\s/.test(raw)) {
    const cleaned = raw.replace(/\s+/g, '')
    e.target.value = cleaned
    email.value = cleaned
    emailErro.value = 'O e-mail não pode conter espaços.'
    return
  }
  email.value = raw
  validarEmail()
}

/**
 * onEmailPaste(e: ClipboardEvent)
 * - Saneia espaços no conteúdo colado e aciona validação assincronamente.
 */
function onEmailPaste(e) {
  const pasted = (e.clipboardData?.getData('text') || '').replace(/\s+/g, '')
  email.value = pasted
  requestAnimationFrame(() => validarEmail())
}

/**
 * onSenhaInput(e: InputEvent)
 * - Remove espaços e valida comprimento mínimo.
 * - Atualiza senhaErro conforme necessário.
 */
function onSenhaInput(e) {
  const raw = String(e.target.value || '')
  if (/\s/.test(raw)) {
    const cleaned = raw.replace(/\s+/g, '')
    e.target.value = cleaned
    senha.value = cleaned
    senhaErro.value = 'A senha não pode conter espaços.'
    return
  }
  senha.value = raw
  validarSenha()
}

/**
 * onSenhaPaste(e: ClipboardEvent)
 * - Saneia espaços no conteúdo colado e aciona validação assincronamente.
 */
function onSenhaPaste(e) {
  const pasted = (e.clipboardData?.getData('text') || '').replace(/\s+/g, '')
  senha.value = pasted
  requestAnimationFrame(() => validarSenha())
}

/**
 * validarEmail()
 * - Regras: não vazio (silencioso), sem espaços, regex básica user@host.tld,
 *   domínio precisa estar em ALLOWED_PROVIDERS.
 * - Mensagens de erro são genéricas para o usuário final.
 * Complexidade: O(n) no tamanho da string.
 */
function validarEmail() {
  const v = String(email.value || '')
  if (!v) { emailErro.value = ''; return }
  if (/\s/.test(v)) { emailErro.value = 'O e-mail não pode conter espaços.'; return }
  const basicOk = /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v)
  if (!basicOk) { emailErro.value = 'Digite um e-mail válido.'; return }
  const domain = v.split('@')[1]?.toLowerCase() || ''
  if (!ALLOWED_PROVIDERS.includes(domain)) {
    emailErro.value = 'Digite um e-mail válido.'; return
  }
  emailErro.value = ''
}

/**
 * validarSenha()
 * - Regras: não vazio (silencioso), mínimo 8 chars, sem espaços.
 * Complexidade: O(n) no tamanho da string.
 */
function validarSenha() {
  const v = String(senha.value || '')
  if (!v) { senhaErro.value = ''; return }
  if (v.length < 8) { senhaErro.value = 'A senha deve ter no mínimo 8 caracteres.'; return }
  if (/\s/.test(v)) { senhaErro.value = 'A senha não pode conter espaços.'; return }
  senhaErro.value = ''
}

/**
 * clearErro(field: 'email' | 'senha')
 * - Limpa a mensagem de erro do campo focado.
 * Exemplo:
 *   <input @focus="clearErro('email')" />
 */
function clearErro(field) {
  if (field === 'email') emailErro.value = ''
  if (field === 'senha') senhaErro.value = ''
}

// /// ============ Funções Públicas (Ações) ============

/**
 * login(): Promise<void>
 * Fluxo de autenticação tradicional:
 *  1) Sanear espaços em email/senha.
 *  2) Validar campos e abortar se houver erros.
 *  3) POST `${API_BASE}/login` com { email, senha }.
 *  4) Em sucesso (id, nome, email): exibir ok e redirecionar para /dashboard com query.
 *  5) Em falha: exibir mensagem genérica em senhaErro.
 * Side effects: altera estados (loading, ok, erros) e navega com router.push.
 * Erros: tratados com mensagens amigáveis; sem throw.
 */
const login = async () => {
  ok.value = false
  email.value = email.value.replace(/\s+/g, '')
  senha.value = senha.value.replace(/\s+/g, '')
  if (!email.value) emailErro.value = 'O e-mail é obrigatório.'; else validarEmail()
  if (!senha.value) senhaErro.value = 'A senha é obrigatória.'; else validarSenha()
  if (emailErro.value || senhaErro.value) return

  loading.value = true
  try {
    const res = await fetch(`${API_BASE}/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email: email.value, senha: senha.value })
    })
    const data = await res.json().catch(() => ({}))
    if (res.ok && data?.id && data?.nome && data?.email) {
      ok.value = true
      setTimeout(() => router.push({ path: '/dashboard', query: { email: data.email } }), 220)
    } else {
      senhaErro.value = data?.error || 'E-mail ou senha incorretos.'
    }
  } catch {
    senhaErro.value = 'Erro ao conectar com o servidor.'
  }
  loading.value = false
}
</script>

<style scoped>
/* /// ============ Estilos (CSS) ============ */
/* Base visual igual ao register.vue */
.logo-img { width: 290px; height: auto; display: block; user-select: none; -webkit-user-drag: none; }
.center {
  min-height: 100vh; display: flex; align-items: center; justify-content: center;
  background: linear-gradient(135deg, #233e6b 70%, #2479cc 100%);
  font-family: 'Montserrat', Arial, sans-serif;
  scrollbar-gutter: stable both-edges;
}
.card {
  background: rgba(35, 55, 110, .97); border-radius: 24px; padding: 2.6rem 2.6rem 2.2rem;
  box-shadow: 0 8px 36px #17366a34; text-align: center; width: 100%; max-width: 540px;
  animation: fadein .7s; display: flex; flex-direction: column; align-items: center;
}
@keyframes fadein { from { opacity: 0; transform: translateY(40px); } to { opacity: 1; transform: translateY(0); } }
h2 { color: #fff; font-weight: 700; margin: 8px 0 18px; letter-spacing: .2px; }

.field { width: 100%; margin-bottom: 8px; }
.input-wrap { position: relative; display: block; height: 48px; }
input {
  width: 100%; height: 100%; box-sizing: border-box; padding: 0 44px 0 16px;
  border-radius: 14px; border: 1.6px solid #2a4770; background: #26456f; color: #f7faff; font-size: 1.05rem;
  outline: none; transition: border .18s, background .18s, box-shadow .18s;
}
input::placeholder { color: #ffffff; opacity: .8; }
input:focus { border-color: #3cc1ff; background: #2b5488; box-shadow: 0 0 0 3px rgba(60, 193, 255, .18); }
.errorinput { border-color: #ff6b6b !important; background: #3a1f1f !important; }
.erro { color: #ff5b5b; font-size: .90rem; margin: 6px 0 0; text-align: left; width: 100%; line-height: 1.15; }
.senha-group .input-wrap { height: 48px; }
.olho-btn {
  position: absolute; top: 50%; right: 12px; transform: translateY(-50%);
  width: 36px; height: 36px; display: flex; align-items: center; justify-content: center;
  border: none; background: transparent; cursor: pointer; border-radius: 50%; transition: background .15s;
}
.olho-btn:hover { background: rgba(60, 193, 255, .15); }
.olho-btn svg { width: 22px; height: 22px; fill: none; stroke: #36c0ff; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }

/* CTA "Entrar" — idêntico ao register.vue */
.cta-btn {
  width: 100%; padding: .95rem 0; margin-top: 6px; border: none; border-radius: 12px; font-weight: 700; font-size: 1.08rem; color: #fff;
  background: linear-gradient(90deg, #33aaff 30%, #256cbb 100%); box-shadow: 0 3px 14px rgba(13, 51, 94, .35); cursor: pointer;
  position: relative; overflow: hidden; transition: transform .15s, box-shadow .15s;
}
.cta-btn::after {
  content: ""; position: absolute; top: -120%; left: -30%; width: 60%; height: 300%;
  background: linear-gradient(115deg, rgba(255, 255, 255, 0) 10%, rgba(255,255,255,.55) 45%, rgba(255,255,255,0) 70%);
  transform: rotate(25deg) translateX(-120%);
}
.cta-btn:hover { transform: translateY(-1px); box-shadow: 0 8px 26px rgba(10, 53, 95, .45); }
.cta-btn:hover::after { animation: shine .9s ease-out; }
@keyframes shine { to { transform: rotate(25deg) translateX(240%); } }
.cta-btn:disabled { opacity: .7; cursor: wait; }

/* Separador */
.divider { display: flex; align-items: center; width: 100%; margin: 16px 0 8px; gap: 12px; }
.divider::before, .divider::after { content: ""; flex: 1; height: 1px; background: rgba(255,255,255,.25); }
.divider span { color: #fff; font-weight: 600; opacity: .9; font-size: .95rem; }

/* --- AJUSTE DE LARGURA DO BOTÃO GOOGLE ---
   Expandimos o botão azul até ocupar a largura útil do card.
   Basta esticar o item no eixo cruzado do flex container. */
.social-wrap { width: 100%; display: flex; flex-direction: column; align-items: stretch; gap: 8px; }

/* Botão oficial oculto (não ocupa espaço) */
.google-hidden-host { position: absolute; width: 0; height: 0; overflow: hidden; clip: rect(0,0,0,0); }

/* Botão Google custom azul (agora ocupando toda a largura do container) */
.google-cta {
  display: flex; align-items: center; justify-content: center; gap: 10px;
  width: 100%; padding: .95rem 0; margin-top: 2px; border: none; border-radius: 12px;
  font-weight: 700; font-size: 1.02rem; color: #fff; cursor: pointer;
  background: linear-gradient(90deg, #2aa3ff 25%, #1e6ec2 100%);
  box-shadow: 0 3px 14px rgba(13, 51, 94, .35); transition: transform .15s, box-shadow .15s, filter .15s;
}
.google-cta:hover { transform: translateY(-1px); box-shadow: 0 8px 26px rgba(10, 53, 95, .45); }
.google-cta:disabled { opacity: .75; cursor: wait; }
.g-logo { display: inline-flex; width: 22px; height: 22px; }

/* Feedbacks */
.ok { color: #1edd9d; font-size: 1rem; margin-top: 10px; text-align: center; }
.center-erro { text-align: center; }
.register-link { margin-top: 18px; font-size: 1.02rem; color: #e7f3ff; }
.register-link a { color: #40dbff; text-decoration: underline; }
.register-link a:hover { color: #fff; text-shadow: 0 0 8px rgba(64,219,255,.6); }

/* Acessibilidade / motion */
@media (prefers-reduced-motion: reduce) {
  .card { animation: none; }
  .cta-btn:hover, .google-cta:hover { transform: none; box-shadow: 0 3px 14px rgba(13, 51, 94, .35); }
  .cta-btn:hover::after { animation: none; }
}
</style>
