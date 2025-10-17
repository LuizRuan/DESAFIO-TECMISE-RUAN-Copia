<!--
/// Projeto: Tecmise
/// Arquivo: pages/index.vue
/// Responsabilidade: Página inicial (landing) com card central, identidade visual e CTA para /login.
/// Dependências principais: Nuxt 3 (definePageMeta, useSeoMeta, useHead), Vue 3 (SFC), NuxtLink (vue-router)
/// Pontos de atenção: Rota /login deve existir; asset /ICON.png precisa estar disponível; fonte remota (Google Fonts); ver notas em "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - Sem constantes neste arquivo. Configurações de SEO e <head> no bloco <script>.
///
/// ============ Tipos & Interfaces ============
/// - Não há tipos/TS explícitos além do uso de <script setup lang="ts">.
///
/// ============ Variáveis de Módulo ============
/// - Não há estado/refs neste arquivo.
///
/// ============ Funções Públicas ============
/// - Não há funções exportadas. Página é um SFC padrão do Nuxt.
///
/// ============ Funções Internas (helpers) ============
/// - Não há helpers. Toda a lógica é declarativa (SEO/head).
///
/// ============ Inicialização/Bootstrap ============
/// - Metadados e head são aplicados imediatamente via auto-import do Nuxt.
-->

<template>
  <!--
    =====================================================================
    📄 index.vue — Landing / Página inicial (versão detalhada e otimizada)
    =====================================================================

    🎯 Objetivo
      - Exibir um cartão centralizado com a identidade da Tecmise.
      - Título, subtítulo e CTA ("Entrar") para navegação até /login.

    🧭 Estrutura Semântica
      <main.center>   — bloco principal (landmark A11Y)
        <section.card> — agrupamento do conteúdo do card
          <img>        — logotipo (alt descritivo)
          <h2>         — headline principal
          <p>          — descrição curta
          <NuxtLink>   — CTA para /login (SPA, sem reload)

    ♿ Acessibilidade (A11Y)
      - Landmarks: <main> e <section>.
      - Cabeçalho com id e aria-labelledby.
      - Foco visível no CTA (keyboard-friendly).
      - Respeita prefers-reduced-motion.

    🔍 SEO
      - Título e descrição via useSeoMeta/useHead.
      - Open Graph básico para compartilhamento.

    ⚡ Performance
      - Google Fonts com preconnect (sem bloquear render).
      - <img> com decoding="async" e loading="eager" (acima da dobra).
      - Animações pausadas quando usuário prefere menos movimento.

    🧪 Teste rápido
      1) npm run dev
      2) http://localhost:3000
      3) Clique em "Entrar" → rota /login (sem reload)

    🛠️ Notas de Engenharia
      - Mantemos CSS scoped para evitar vazamentos.
      - Mantemos o look & feel original (cores, dimensões, animações).
      - Centralizamos o head no componente para evitar mexer no nuxt.config.
  -->

  <!-- /// ============ Marcações & Estrutura Semântica ============ -->
  <main class="center">
    <!-- role/aria para melhor leitura por leitores de tela -->
    <section class="card" aria-labelledby="headline" aria-describedby="subtitle">
      <!-- 🖼️ Logo — acima da dobra: eager; decoding assíncrono -->
      <img
        src="/ICON.png"
        alt="Logo Tecmise"
        class="logo-img"
        decoding="async"
        loading="eager"
        width="320"
        height="96"
      />

      <!-- 🧷 Headline principal -->
      <h2 id="headline" class="title">Bem-vindo</h2>

      <!-- 📝 Mensagem curta de valor -->
      <p id="subtitle" class="subtitle">
        O sistema completo para gerenciamento escolar com praticidade e eficiência.
      </p>

      <!-- 🚪 CTA (SPA: sem recarregar) -->
      <NuxtLink
        to="/login"
        class="cta-btn"
        aria-label="Entrar no sistema Tecmise"
      >
        Entrar
      </NuxtLink>

      <!-- 🔒 Noscript: fallback simples para navegadores sem JS -->
      <noscript>
        <p class="noscript">
          O JavaScript está desativado. Utilize o menu superior para navegar até <code>/login</code>.
        </p>
      </noscript>
    </section>
  </main>
</template>

<script setup lang="ts">
/*
  ============================================================================
  🧠 <script setup lang="ts">
  ============================================================================
  - Usa auto-imports do Nuxt (definePageMeta, useHead, useSeoMeta).
  - Define meta tags de SEO e links de fonte/otimizações críticas no head.
  - Sem carregamento da fonte via DOM runtime (evita FOUT extra e mantém SSR).
  - Tipagem TS pronta caso futuramente adicione estados/props.

  TODO: Avaliar i18n para título/descrição; hoje está fixo em PT-BR.
*/

/**
 * Configura metadados da página para o roteador/nuxt context.
 *
 * Objetivo:
 * - Declarar metaconfig da rota/página (ex.: middleware no futuro).
 *
 * Efeitos colaterais:
 * - Atualiza metadados de rota no SSR/CSR conforme Nuxt.
 *
 * Dependências:
 * - Auto-import Nuxt 3 (definePageMeta).
 *
 * Exemplo:
 *  // definePageMeta({ middleware: ['public-only'] })
 */
definePageMeta({
  // middleware: ['public-only'] // exemplo
})

/**
 * Define metatags de SEO/OpenGraph/Twitter Card.
 *
 * Parâmetros:
 * - title: string — Título exibido no <title>.
 * - description: string — Descrição para motores de busca.
 * - ogTitle/ogDescription/ogType: OG básico.
 * - twitterCard: "summary" (sem imagem grande).
 *
 * Retorno:
 * - void (registra as metas no contexto Nuxt).
 *
 * Efeitos colaterais:
 * - Impacta snippets/preview de compartilhamento e SERP.
 *
 * Observações:
 * - Consistência com conteúdo visual (headline e subtítulo).
 * - Ajuste fino de card (ex.: "summary_large_image") pode ser avaliado.
 */
useSeoMeta({
  title: 'Bem-vindo | Tecmise',
  description:
    'Sistema completo para gerenciamento escolar com praticidade e eficiência.',
  ogTitle: 'Tecmise — Plataforma de Gestão Escolar',
  ogDescription:
    'Gestão escolar moderna com processos simples e eficientes.',
  ogType: 'website',
  // Ajustes finos que costumam ajudar snippet/preview
  twitterCard: 'summary',
})

/**
 * Injeta links/fontes no <head>.
 *
 * Parâmetros:
 * - link[]:
 *   - preconnect para fonts.googleapis.com e fonts.gstatic.com
 *   - stylesheet para família Poppins (400/600/700), display=swap
 *
 * Efeitos colaterais:
 * - Melhora performance de fontes e evita blocking excessivo.
 *
 * Riscos:
 * - Dependência de CDN externa (conectividade/privacidade).
 *
 * Exemplo:
 *  useHead({ link: [{ rel: 'preconnect', href: '...' }] })
 *
 * TODO: Considerar self-host da fonte se houver requisitos de compliance.
 */
useHead({
  link: [
    // Preconnects recomendados pelo Google Fonts
    { rel: 'preconnect', href: 'https://fonts.googleapis.com' },
    { rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: '' },
    {
      rel: 'stylesheet',
      href:
        'https://fonts.googleapis.com/css2?family=Poppins:wght@400;600;700&display=swap',
    },
  ],
})
</script>

<style scoped>
/* ==========================================================================
   🎨 Estilização com escopo (scoped)
   - Mantém o design original, adicionando pequenos toques de A11Y/performance.
   ========================================================================== */

/* ===========================
   🧱 Layout base de fundo
   =========================== */
.center {
  min-height: 100vh;              /* ocupa a viewport inteira */
  display: flex;                   /* flexbox para centralização */
  align-items: center;             /* vertical */
  justify-content: center;         /* horizontal */
  background: linear-gradient(135deg, #233e6b 70%, #2479cc 100%);

  /* Família primária + fallbacks */
  font-family: "Poppins", system-ui, -apple-system, Segoe UI, Roboto, Ubuntu, Cantarell, Arial, sans-serif;

  /* Evita “pulo” quando barra de rolagem aparece/desaparece em sistemas que suportam */
  scrollbar-gutter: stable both-edges;
}

/* ===========================
   🗂️ Card/Container do conteúdo
   =========================== */
.card {
  background: rgba(35, 55, 110, 0.97);
  border-radius: 22px;
  padding: 3rem 3rem 2.4rem;
  box-shadow: 0 8px 36px #17366a34;
  text-align: center;
  width: 100%;
  max-width: 560px;
  animation: fadein 0.7s;

  display: flex;
  flex-direction: column;
  align-items: center;
}

/* ===========================
   🖼️ Logo
   =========================== */
.logo-img {
  width: 320px;     /* mantém o tamanho visual presente no layout */
  height: auto;     /* preserva proporção */
  display: block;
  margin-bottom: 8px;
  image-rendering: -webkit-optimize-contrast; /* melhora nitidez em alguns UAs */
  user-select: none; /* evita seleção acidental */
  -webkit-user-drag: none; /* evita arrastar em desktop */
}

/* ===========================
   🏷️ Título
   =========================== */
.title {
  color: #ffffff;
  font-weight: 700;
  font-size: 2rem;
  margin: -2px 0 14px;
  line-height: 1.2;
  letter-spacing: 0.2px;
}

/* ===========================
   📝 Subtítulo
   =========================== */
.subtitle {
  font-size: 1.02rem;
  color: #ffffff;
  opacity: 0.9;
  margin: -4px 0 22px;
  max-width: 46ch;  /* legibilidade: limita largura de linha */
}

/* ==========================================================================
   🔘 Botão "Entrar" — mesmo comportamento visual do login.vue
   ========================================================================== */
.cta-btn{
  width: 100%;
  padding: .95rem 0;
  border: none;
  border-radius: 12px;
  font-weight: 700;
  font-size: 1.08rem;
  color: #fff;
  background: linear-gradient(90deg, #33aaff 30%, #256cbb 100%);
  box-shadow: 0 3px 14px rgba(13,51,94,.35);
  text-decoration: none;
  text-align: center;
  cursor: pointer;

  position: relative;
  overflow: hidden;

  transition: transform .15s, box-shadow .15s;
}

/* ♿ Foco visível para teclado */
.cta-btn:focus-visible {
  outline: 3px solid #ffffff;
  outline-offset: 3px;
}

/* ✨ Fita de brilho */
.cta-btn::after{
  content:"";
  position:absolute;
  top:-120%;
  left:-30%;
  width:60%;
  height:300%;
  background:linear-gradient(
    115deg,
    rgba(255,255,255,0) 10%,
    rgba(255,255,255,.55) 45%,
    rgba(255,255,255,0) 70%
  );
  transform: rotate(25deg) translateX(-120%);
}

.cta-btn:hover{
  transform: translateY(-1px);
  box-shadow: 0 8px 26px rgba(10,53,95,.45);
}
.cta-btn:hover::after{
  animation: shine .9s ease-out;
}

/* ▶️ Animação do brilho */
@keyframes shine{
  to { transform: rotate(25deg) translateX(240%); }
}

/* 🌫️ Animação de entrada do card */
@keyframes fadein {
  0% { opacity: 0; transform: translateY(40px); }
  100% { opacity: 1; transform: translateY(0); }
}

/* 💤 Respeita preferências do usuário para reduzir movimento */
@media (prefers-reduced-motion: reduce) {
  .card { animation: none; }
  .cta-btn:hover { transform: none; box-shadow: 0 3px 14px rgba(13,51,94,.35); }
  .cta-btn:hover::after { animation: none; }
}

/* 🧯 Mensagem para <noscript> */
.noscript {
  margin-top: 16px;
  font-size: .92rem;
  color: #e9f1ff;
  opacity: .8;
}
</style>