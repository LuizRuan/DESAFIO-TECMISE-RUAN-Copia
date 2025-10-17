<!--
/// Projeto: Tecmise
/// Arquivo: components/ConfirmarExclusaoModal.vue
/// Responsabilidade: Modal de confirmação de exclusão com mensagens contextualizadas e foco inicial no botão de ação.
/// Dependências principais: Vue 3 (refs/computed/watchEffect/nextTick, lifecycle), <transition>.
/// Pontos de atenção: aria-describedby aponta sempre para `descId`, mas o elemento descrito é condicional; ver "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - IDs fixos para A11Y (`titleId`, `descId`).
///
/// ============ Tipos & Interfaces ============
/// - Props aceitas: { show, nomeAlvo, tipo, titulo, descricao, estudante? }.
///   Compatibilidade com versões anteriores através de `estudante`.
///
/// ============ Variáveis de Módulo ============
/// - Refs: `btnExcluir`.
///
/// ============ Funções Públicas ============
/// - (via emits) onConfirmar → 'confirmar'; onCancelar → 'cancelar'.
///
/// ============ Funções Internas (helpers) ============
/// - onEsc: fecha com tecla ESC quando o modal está visível.
///
/// ============ Inicialização/Bootstrap ============
/// - Event listener global para ESC; focus do botão "Excluir" ao abrir (watchEffect + nextTick).
-->

<template>
  <!--
    =====================================================================
    🗑️ ConfirmarExclusaoModal — Estrutura & A11Y
    =====================================================================

    ♿ Acessibilidade
      - role="dialog" + aria-modal="true" no backdrop.
      - aria-labelledby aponta para o <h3> com ID estável.
      - aria-describedby aponta para submensagem (quando renderizada).
      - Foco inicial é movido para o botão "Excluir" ao abrir.

    🧭 Estrutura
      <transition name="modal">
        <div.modal-bg v-if="show" @click.self="onCancelar">
          <div.modal-card @click.stop>
            <h3.modal-title :id="titleId"> ... </h3>
            <p.msg> ... </p>
            <p.sub v-if="mostrarLinha2" :id="descId"> ... </p>
            <div.modal-btns>
              <button.btn--danger ref="btnExcluir" @click="onConfirmar">Excluir</button>
              <button.btn--primary @click="onCancelar">Cancelar</button>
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
      @click.self="onCancelar"
    >
      <div class="modal-card" @click.stop>
        <!-- Título -->
        <h3 :id="titleId" class="modal-title">
          {{ titulo || 'Confirmar exclusão' }}
        </h3>

        <!-- Mensagem principal -->
        <p class="msg">
          <template v-if="tipoFinal === 'aluno'">
            Tem certeza que deseja remover o aluno
            <strong v-if="nomeFinal" class="alvo">“{{ nomeFinal }}”</strong>?
          </template>
          <template v-else>
            Tem certeza de que deseja remover
            <strong v-if="nomeFinal" class="alvo">“{{ nomeFinal }}”</strong>?
          </template>
        </p>

        <!-- Submensagem (apenas quando não for aluno) -->
        <p v-if="mostrarLinha2" :id="descId" class="sub">
          {{ linha2Text }}
        </p>

        <!-- Ações -->
        <div class="modal-btns">
          <button
            ref="btnExcluir"
            type="button"
            class="btn btn--danger"
            @click="onConfirmar"
          >
            Excluir
          </button>

          <button
            type="button"
            class="btn btn--primary"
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
    - Confirmar uma ação destrutiva (exclusão), com contexto do alvo.
    - Garantir foco inicial em ação primária de confirmação ao abrir.
  Contratos:
    - Props:
      - show: boolean            → controla exibição do modal.
      - nomeAlvo: string         → nome a ser destacado na mensagem.
      - tipo: string             → "aluno" | "" (genérico).
      - titulo: string           → título customizável (fallback padrão).
      - descricao: string        → submensagem (quando tipo ≠ "aluno").
      - estudante?: { nome }     → compat legado; se presente, assume tipo "aluno".
    - Emits:
      - 'confirmar' | 'cancelar' → ações do usuário.
*/
import { ref, nextTick, watchEffect, computed, onMounted, onBeforeUnmount } from 'vue'

/** Props (inclui compat com versão anterior via `estudante`). */
const props = defineProps({
  show: { type: Boolean, default: false },
  nomeAlvo: { type: String, default: '' },
  tipo: { type: String, default: '' }, // 'aluno' | genérico
  titulo: { type: String, default: '' },
  descricao: { type: String, default: '' },

  // compat com versão anterior
  estudante: { type: Object, default: null } // { nome }
})

/** Emits suportados pelo componente. */
const emit = defineEmits(['confirmar', 'cancelar'])

/** IDs A11Y fixos para rotular e descrever o diálogo. */
const titleId = 'confirmar-exclusao-title'
const descId  = 'confirmar-exclusao-desc'

/** Ref para receber o foco inicial ao abrir. */
const btnExcluir = ref(null)

/** =========================
 * Derivados (computed)
 * ========================= */
/** Nome final a exibir (prioriza prop direta, cai para estudante.nome). */
const nomeFinal = computed(() => props.nomeAlvo || props.estudante?.nome || '')
/** Tipo final (prioriza prop direta, cai para 'aluno' se estudante existiu). */
const tipoFinal = computed(() => props.tipo || (props.estudante ? 'aluno' : ''))
/** Submensagem só aparece quando não é "aluno". */
const mostrarLinha2 = computed(() => tipoFinal.value !== 'aluno')
/** Texto da submensagem (fallback padrão). */
const linha2Text = computed(() => props.descricao || 'Todos os alunos serão apagados automaticamente.')

/** =========================
 * Foco inicial ao abrir
 * ========================= */
/**
 * Quando `show` muda para true, aguarda o próximo tick para garantir
 * que o botão está no DOM, então foca em `btnExcluir`.
 */
watchEffect(async () => {
  if (props.show) {
    await nextTick()
    btnExcluir.value?.focus()
  }
})

/** =========================
 * Handlers de ação
 * ========================= */
/** Confirma a exclusão e emite para o pai. */
function onConfirmar(){ emit('confirmar') }
/** Cancela/fecha o modal e emite para o pai. */
function onCancelar(){ emit('cancelar') }
/** Fecha ao pressionar ESC quando visível. */
function onEsc(e){ if (e.key === 'Escape' && props.show) onCancelar() }

/** =========================
 * Ciclo de vida (listener global)
 * ========================= */
onMounted(() => document.addEventListener('keydown', onEsc))
onBeforeUnmount(() => document.removeEventListener('keydown', onEsc))
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — ConfirmarExclusaoModal (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém as mesmas regras/valores do original. Organização por seções e
   indentação consistente. Integra-se ao <transition name="modal">.
   ========================================================================== */

/* /// ============ Backdrop/Overlay ============ */
/* Camada de fundo translúcida que centraliza o card */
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
  width: 90%; max-width: 540px;
  box-shadow: 0 12px 50px #16213a42;
  text-align: center;
  padding: 2rem 1.6rem 1.4rem;
  animation: modal-pop .28s cubic-bezier(.25,.46,.45,.94);
}

/* Pop-in leve (escala + fade) */
@keyframes modal-pop { from { transform: scale(.94); opacity: 0; } to { transform: scale(1); opacity: 1; } }

/* /// ============ Tipografia ============ */
.modal-title{ color:#3bc7ff; font-weight:700; font-size:1.18rem; margin-bottom:.7rem; }
.msg{ color:#fff; font-weight:700; font-size:1.02rem; margin:.2rem 0 .2rem; }
.alvo{ color:#fff; font-weight:900; }
.sub{ color:#e6f2ff; opacity:.95; font-weight:600; font-size:.98rem; margin:0 0 1.1rem; }

/* /// ============ Ações/Buttons ============ */
/* Container dos botões de ação */
.modal-btns{ display:flex; gap:12px; justify-content:center; }

/* Transição do modal (compat com classe global "modal") */
.modal-enter-active,.modal-leave-active{ transition:opacity .18s ease; }
.modal-enter-from,.modal-leave-to{ opacity:0; }

/* === Botões locais (quando não houver CSS global) === */
.modal-btns .btn{
  padding:.62rem 1.09rem;
  border-radius:7px;
  border:none;
  font-size:1rem;
  font-weight:700;
  cursor:pointer;
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s, background .17s, color .17s;
}

/* Primário (azul com gradiente e animação de “wipe”) */
.modal-btns .btn--primary{
  background:linear-gradient(90deg,#32e0ff 30%, #2956a6 100%);
  background-size:200% 100%;
  background-position:0 0;
  color:#fff;
  box-shadow:0 6px 16px rgba(50,224,255,.15);
}
.modal-btns .btn--primary:hover,
.modal-btns .btn--primary:focus-visible{
  transform: translateY(-1px) scale(1.02);
  filter: brightness(1.06);
  background-position:100% 0;
  box-shadow:0 10px 24px rgba(50,224,255,.28);
  outline:none;
}
.modal-btns .btn--primary:active{
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
  box-shadow:0 4px 12px rgba(50,224,255,.2);
}

/* Perigo/Cancelar (escuro → vermelho no hover) */
.modal-btns .btn--danger{
  background:#2b334b;
  color:#f64f61;
  box-shadow:0 6px 16px rgba(15,25,45,.25);
}
.modal-btns .btn--danger:hover,
.modal-btns .btn--danger:focus-visible{
  background:#ff5b5b;
  color:#fff;
  transform: translateY(-1px);
  box-shadow:0 10px 22px rgba(255,91,91,.25);
  outline:none;
}
.modal-btns .btn--danger:active{
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
}
</style>
