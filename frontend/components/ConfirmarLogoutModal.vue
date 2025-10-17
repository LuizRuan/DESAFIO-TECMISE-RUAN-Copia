<!--
/// Projeto: Tecmise
/// Arquivo: components/ConfirmarLogoutModal.vue
/// Responsabilidade: Modal de confirmação de logout, com foco inicial no botão "Sair" e suporte básico a teclado/click fora.
/// Dependências principais: Vue 3 (ref, watch, nextTick), <transition>.
/// Pontos de atenção: ESC funciona apenas se o foco estiver no container com keydown; não há trap de foco; rolagem do fundo não é bloqueada. Ver "⚠ Observações Técnicas".
///
/// ============ Configurações & Constantes ============
/// - IDs A11Y fixos (titleId, descId) para aria-labelledby/aria-describedby.
///
/// ============ Tipos & Interfaces ============
/// - Props: { show: boolean }.
/// - Emits: 'confirmar' | 'cancelar'.
///
/// ============ Variáveis de Módulo ============
/// - Refs: btnSair (para foco inicial).
///
/// ============ Funções Públicas ============
/// - onConfirmar(): emite 'confirmar'.
/// - onCancelar(): emite 'cancelar'.
///
/// ============ Funções Internas (helpers) ============
/// - watch(show): ao abrir, aplica foco no botão principal após nextTick.
///
/// ============ Inicialização/Bootstrap ============
/// - Sem listeners globais; comportamento é local ao componente.
-->

<template>
  <!--
    =====================================================================
    🔒 ConfirmarLogoutModal — Estrutura & A11Y
    =====================================================================

    ♿ Acessibilidade
      - role="dialog" + aria-modal="true".
      - aria-labelledby/aria-describedby com IDs estáveis.
      - tabindex="-1" no backdrop torna-o focável se necessário.
      - ESC: tratado por @keydown.esc no backdrop (ver Observações Técnicas).

    🧭 Estrutura
      <transition name="modal">
        <div.modal-bg v-if="show" ... @click.self="onCancelar">
          <div.modal-card @click.stop>
            <h3.modal-title :id="titleId">Sair da Conta</h3>
            <p.modal-text :id="descId">Tem certeza...?</p>
            <div.modal-btns>
              <button.btn-danger ref="btnSair" @click="onConfirmar">Sair</button>
              <button.btn-cancelar @click="onCancelar">Cancelar</button>
            </div>
          </div>
        </div>
      </transition>
  -->
  <transition name="modal">
    <div
      v-if="show"
      class="modal-bg"
      role="dialog"
      aria-modal="true"
      :aria-labelledby="titleId"
      :aria-describedby="descId"
      tabindex="-1"
      @keydown.esc.stop.prevent="onCancelar"
      @click.self="onCancelar"
    >
      <div class="modal-card" @click.stop>
        <!-- Título -->
        <h3 :id="titleId" class="modal-title">Sair da Conta</h3>

        <!-- Mensagem -->
        <p :id="descId" class="modal-text">
          Tem certeza que deseja sair da conta?
        </p>

        <!-- Ações -->
        <div class="modal-btns">
          <button
            ref="btnSair"
            type="button"
            class="btn-danger"
            @click="onConfirmar"
          >
            Sair
          </button>
          <button
            type="button"
            class="btn-cancelar"
            @click="onCancelar"
          >
            Cancelar
          </button>
        </div>
      </div>
    </div>
  </transition>
</template>

<script setup>
/*
  ============================================================================
  🧠 Script — API do Componente
  ============================================================================
  Objetivo:
    - Confirmar a ação de logout com feedback visual simples.
    - Ao abrir, focar o botão principal ("Sair") para fluxo de teclado.

  Contratos:
    - Props:
      - show: boolean → controla visibilidade do modal.
    - Emits:
      - 'confirmar'   → usuário confirmou o logout.
      - 'cancelar'    → usuário cancelou (ou clicou fora/ESC).
*/
import { ref, watch, nextTick } from 'vue'

/* Props */
const props = defineProps({
  show: { type: Boolean, default: false }
})

/* Emits */
const emit = defineEmits(['confirmar', 'cancelar'])

/* IDs e refs (A11Y + foco) */
const titleId = 'confirmar-logout-title'
const descId  = 'confirmar-logout-desc'
const btnSair = ref(null)

/**
 * Foco automático no botão "Sair" quando o modal abre.
 * - Espera o próximo tick para garantir que o DOM foi atualizado.
 */
watch(() => props.show, async (v) => {
  if (v) {
    await nextTick()
    btnSair.value?.focus()
  }
})

/** Dispara confirmação de logout. */
function onConfirmar () { emit('confirmar') }

/** Cancela/fecha o modal. */
function onCancelar  () { emit('cancelar') }
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — ConfirmarLogoutModal (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém regras/valores originais. Estruturado por seções para leitura ágil.
   ========================================================================== */

/* /// ============ Overlay/Backdrop ============ */
/* Camada de fundo translúcida e centragem do card */
.modal-bg{
  position: fixed; inset: 0;
  background: rgba(23, 40, 64, 0.74);
  display: flex; align-items: center; justify-content: center;
  z-index: 9999;
}

/* /// ============ Card/Container ============ */
/* Cartão com raio, sombra e animação de entrada */
.modal-card{
  background: #183765;
  border-radius: 15px;
  width: min(430px, 90%);
  padding: 2.1rem 1.5rem 1.7rem;
  box-shadow: 0 12px 50px #16213a42;
  text-align: center;
  animation: modal-pop .3s cubic-bezier(.25,.46,.45,.94);
}

/* Pop-in do card (escala + fade) */
@keyframes modal-pop {
  from { transform: scale(.9); opacity: 0; }
  to   { transform: scale(1); opacity: 1; }
}

/* /// ============ Tipografia ============ */
.modal-title{
  color:#3bc7ff; font-weight:700; font-size:1.16rem;
  margin-bottom: 17px;
}
.modal-text{
  color:#fff; font-size:1.05rem;
  margin-bottom:18px;
}

/* /// ============ Área de Botões ============ */
.modal-btns{
  display:flex; gap:12px; justify-content:center;
  margin-top:6px;
}

/* Botão Sair — estilo de ação perigosa (vermelho) */
.btn-danger{
  padding:.62rem 1.09rem; border-radius:7px; border:none;
  font-size:1.01rem; font-weight:700; cursor:pointer;
  background:#ff5b5b; color:#fff;
  transition: transform .16s, background .18s, box-shadow .16s;
  box-shadow:0 6px 16px rgba(255,91,91,.25);
}
.btn-danger:hover,
.btn-danger:focus-visible{
  background:#e04848;
  transform: translateY(-1px);
  box-shadow:0 10px 22px rgba(255,91,91,.3);
  outline:none;
}
.btn-danger:active{
  transform: translateY(0) scale(.97);
  filter: brightness(.95);
}

/* Botão Cancelar — estilo neutro coerente com o design system */
.btn-cancelar{
  padding:.62rem 1.09rem; border-radius:7px; border:none;
  font-size:1.01rem; font-weight:700; cursor:pointer;
  background:#2b334b; color:#f64f61;
  transition: transform .16s, background .18s, color .18s, box-shadow .16s;
  box-shadow:0 6px 16px rgba(15,25,45,.25);
}
.btn-cancelar:hover,
.btn-cancelar:focus-visible{
  background:#ff5b5b; color:#fff;
  transform: translateY(-1px);
  box-shadow:0 10px 22px rgba(255,91,91,.25);
  outline:none;
}
.btn-cancelar:active{
  transform: translateY(0) scale(.97);
  filter: brightness(.95);
}
</style>
