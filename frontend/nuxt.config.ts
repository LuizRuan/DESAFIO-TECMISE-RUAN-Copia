// nuxt.config.ts — mantém seu config, silencia os avisos de COOP/COEP
// e adiciona meta headers como fallback. Nada foi removido.

export default defineNuxtConfig({
  // Desativa Nuxt DevTools (evita ruído no console em dev)
  devtools: { enabled: false },

  css: ['@/assets/css/base.css'],

  app: {
    head: {
      title: 'Tecmise',
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1' },

        // Fallback via <meta> — alguns proxies/caches ignoram headers do dev server.
        // Mantém coerente com os headers do Vite/Nitro abaixo.
        { 'http-equiv': 'Cross-Origin-Opener-Policy', content: 'unsafe-none' },
        { 'http-equiv': 'Cross-Origin-Embedder-Policy', content: 'unsafe-none' }
      ]
    }
  },

  // ✅ Variáveis públicas
  runtimeConfig: {
    public: {
      GOOGLE_CLIENT_ID: process.env.NUXT_PUBLIC_GOOGLE_CLIENT_ID || '',
      API_BASE: process.env.NUXT_PUBLIC_API_BASE || 'http://localhost:8080',
    }
  },

  // 🔧 DEV (Vite): remove COOP/COEP
  vite: {
    server: {
      headers: {
        'Cross-Origin-Opener-Policy': 'unsafe-none',
        'Cross-Origin-Embedder-Policy': 'unsafe-none'
      }
    }
  },

  // 🚀 PROD (Nitro): idem
  nitro: {
    routeRules: {
      '/**': {
        headers: {
          'cross-origin-opener-policy': 'unsafe-none',
          'cross-origin-embedder-policy': 'unsafe-none'
        }
      }
    }
  }
})
