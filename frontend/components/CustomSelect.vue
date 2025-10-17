<!--
/// Projeto: Tecmise
/// Arquivo: components/CustomSelect.vue
/// Responsabilidade: Select custom acessível (combobox + listbox) com suporte a teclado, rolagem ao item ativo e fechamento por clique fora/ESC.
/// Dependências principais: Vue 3 (Composition API), <transition>.
/// Pontos de atenção: Ver "⚠ Observações Técnicas" ao final deste arquivo (SSR/IDs aleatórios, foco no dropdown, ARIA).

/// ============ Configurações & Constantes ============
/// - API pública: v-model (modelValue), options[{ id, nome }], placeholder, maxVisible.
/// - Emits: update:modelValue, change, open, close.
///
/// ============ Tipos & Interfaces ============
/// - options: Array<{ id: string|number, nome: string }>.
///
/// ============ Variáveis de Módulo ============
/// - Estado: open, activeIndex, selectedLabel.
/// - Refs DOM: wrap, listEl, dropdownEl.
/// - IDs A11Y: listId, optionDomId(i), activeOptionId.
///
/// ============ Funções Públicas ============
/// - toggle(), openList(), close(), pick(opt).
///
/// ============ Funções Internas (helpers) ============
/// - looselyEqual(a,b), isSelected(id), onClickOutside, onKeydownGlobal.
/// - onTriggerKeydown (gatilho), onListKeydown (listbox), scrollActiveIntoView.
///
/// ============ Inicialização/Bootstrap ============
/// - Listeners globais: click (captura) para click-outside, keydown (ESC).
-->

<!--
  =====================================================================
  CustomSelect.vue — Visão Geral de A11Y/Teclado
  =====================================================================

  ♿ Acessibilidade
    - Wrapper com role="combobox", aria-expanded/controls/owns e activedescendant.
    - Lista com role="listbox"; itens com role="option" e aria-selected.
    - ID estável por item para uso com aria-activedescendant.

  ⌨ Teclado
    - Gatilho: ArrowDown/Enter/Espaço → abre.
    - Listbox: ↑ ↓ Home End → navega; Enter/Espaço → seleciona; Tab/Escape → fecha.
    - Rolagem automática mantém o foco visível ao navegar.

  🧭 Estrutura
    .cs-wrap[combobox]
      .cs-input (button) ← gatilho visual estilo "input"
      .cs-dropdown[listbox] (transição)
        .cs-header
        .cs-list
          .cs-item[option]*

  🔊 Emits
    - update:modelValue (v-model)
    - change (id selecionado)
    - open / close (abertura/fechamento do dropdown)
-->

<template>
  <div
    class="cs-wrap"
    ref="wrap"
    role="combobox"
    :aria-expanded="open.toString()"
    aria-haspopup="listbox"
    :aria-owns="listId"
    :aria-controls="listId"
    :aria-activedescendant="open && activeOptionId ? activeOptionId : undefined"
  >
    <!-- Gatilho (visual de input) -->
    <button
      type="button"
      class="cs-input"
      :class="{ open }"
      @click="toggle"
      @keydown="onTriggerKeydown"
    >
      <span>{{ selectedLabel || placeholder }}</span>
      <svg class="chev" viewBox="0 0 24 24" aria-hidden="true">
        <path d="M7 10l5 5 5-5z"/>
      </svg>
    </button>

    <!-- Dropdown -->
    <transition name="cs-pop">
      <div
        v-if="open"
        class="cs-dropdown"
        role="listbox"
        :id="listId"
        ref="dropdownEl"
        @keydown.stop.prevent="onListKeydown"
      >
        <div class="cs-header">{{ placeholder }}</div>

        <ul
          class="cs-list"
          ref="listEl"
          :style="{ maxHeight: `calc(${maxVisible} * 42px)` }"
        >
          <li
            v-for="(opt, i) in options"
            :key="String(opt.id)"
            class="cs-item"
            :id="optionDomId(i)"
            :class="{
              active: isSelected(opt.id),
              focused: i === activeIndex
            }"
            role="option"
            :aria-selected="isSelected(opt.id).toString()"
            @click="pick(opt)"
            @mouseenter="activeIndex = i"
          >
            {{ opt.nome }}
          </li>
        </ul>
      </div>
    </transition>
  </div>
</template>

<script setup>
/*
  ============================================================================
  🧠 Script — API e Lógica
  ============================================================================
  Objetivo:
    - Seleção acessível com navegação por teclado e lista virtual simples.
    - Emite eventos de ciclo (open/close) e de valor (v-model/change).
*/
import { ref, computed, onMounted, onBeforeUnmount, watch, nextTick } from 'vue'

/* ===========================================================
   Props / Emits
=========================================================== */
/**
 * Props
 * - modelValue: id do item selecionado (string|number|null)
 * - options: lista de opções no formato { id, nome }
 * - placeholder: rótulo quando nada selecionado
 * - maxVisible: quantos itens cabem sem scroll (altura ~42px/item)
 */
const props = defineProps({
  modelValue: [String, Number, null],
  options: {
    type: Array,
    default: () => [],
    validator: arr => arr.every(o => o && 'id' in o && 'nome' in o)
  },
  placeholder: { type: String, default: 'Selecione Ano e Turma' },
  maxVisible: { type: Number, default: 4 }
})

/** Eventos: v-model e notificações auxiliares. */
const emit = defineEmits(['update:modelValue', 'change', 'open', 'close'])

/* ===========================================================
   State / Refs
=========================================================== */
const open = ref(false)
const wrap = ref(null)
const listEl = ref(null)
const dropdownEl = ref(null)
const triggerWasClicked = ref(false) // reservado (devolve foco ao trigger, se necessário)

/** Índice do item "focado" logicamente dentro da lista. */
const activeIndex = ref(-1)

/** IDs A11Y (usados em aria-* e roles). */
const uid = Math.random().toString(36).slice(2)
const listId = `cs-list-${uid}`
const optionDomId = (i) => `cs-option-${uid}-${i}`
const activeOptionId = computed(() =>
  activeIndex.value >= 0 ? optionDomId(activeIndex.value) : ''
)

/** Label do item selecionado (renderizado no gatilho). */
const selectedLabel = computed(() => {
  const found = props.options.find(o => looselyEqual(o.id, props.modelValue))
  return found?.nome || ''
})

/* ===========================================================
   Helpers
=========================================================== */
/**
 * Compara valores de forma tolerante (e.g., "1" === 1).
 * @param {any} a
 * @param {any} b
 * @returns {boolean}
 */
function looselyEqual(a, b) {
  return String(a) === String(b)
}

/** Retorna se o id corresponde ao item selecionado. */
function isSelected(id) {
  return looselyEqual(id, props.modelValue)
}

/* ===========================================================
   Abrir/fechar dropdown
=========================================================== */
/** Alterna a abertura do dropdown. */
function toggle () {
  if (open.value) close()
  else openList()
}

/**
 * Abre a lista:
 * - Emite 'open'
 * - Posiciona o "foco lógico" no item selecionado (ou primeiro)
 * - Faz scroll até o item ativo
 * - (Tenta) mover foco para o container da lista
 */
async function openList() {
  if (open.value) return
  open.value = true
  emit('open')
  await nextTick()

  const selIndex = Math.max(
    0,
    props.options.findIndex(o => looselyEqual(o.id, props.modelValue))
  )
  activeIndex.value = selIndex === -1 ? 0 : selIndex
  scrollActiveIntoView()

  // Observação: <div> não é naturalmente focável; ver "⚠ Observações Técnicas".
  dropdownEl.value?.focus?.()
}

/** Fecha a lista e emite 'close'. */
function close() {
  if (!open.value) return
  open.value = false
  emit('close')
  triggerWasClicked.value = false
}

/* ===========================================================
   Seleção
=========================================================== */
/** Emite v-model e change, e fecha o dropdown. */
function pick (opt) {
  emit('update:modelValue', opt.id)
  emit('change', opt.id)
  close()
}

/* ===========================================================
   Clique fora / Teclado global
=========================================================== */
/** Fecha ao clicar fora do wrapper. */
function onClickOutside(e) {
  if (!wrap.value) return
  if (!wrap.value.contains(e.target)) close()
}

/** Fecha ao pressionar ESC (fallback global). */
function onKeydownGlobal(e) {
  if (e.key === 'Escape') close()
}

/* ===========================================================
   Teclado no gatilho (botão visual)
=========================================================== */
/**
 * - ArrowDown/Enter/Espaço: abre a lista.
 * - Nota: enquanto aberto, setas aqui não navegam (ver Observações).
 */
function onTriggerKeydown(e) {
  if (e.key === 'ArrowDown' || e.key === 'Enter' || e.key === ' ') {
    e.preventDefault()
    triggerWasClicked.value = true
    openList()
  }
}

/* ===========================================================
   Teclado na lista (listbox)
=========================================================== */
/**
 * ↑ ↓ Home End → navega
 * Enter/Espaço → seleciona
 * Tab/Escape   → fecha
 */
function onListKeydown(e) {
  const max = props.options.length - 1
  if (!props.options.length) return close()

  switch (e.key) {
    case 'ArrowDown':
      activeIndex.value = Math.min(max, activeIndex.value + 1)
      scrollActiveIntoView()
      break
    case 'ArrowUp':
      activeIndex.value = Math.max(0, activeIndex.value - 1)
      scrollActiveIntoView()
      break
    case 'Home':
      activeIndex.value = 0
      scrollActiveIntoView()
      break
    case 'End':
      activeIndex.value = max
      scrollActiveIntoView()
      break
    case 'Enter':
    case ' ':
      if (activeIndex.value >= 0) {
        const opt = props.options[activeIndex.value]
        pick(opt)
      }
      break
    case 'Tab':
    case 'Escape':
      close()
      break
  }
}

/* ===========================================================
   Rolagem do item focado
=========================================================== */
/** Garante que o item ativo esteja visível dentro da lista. */
function scrollActiveIntoView() {
  const i = activeIndex.value
  if (i < 0) return
  const el = document.getElementById(optionDomId(i))
  const list = listEl.value
  if (!el || !list) return

  const elTop = el.offsetTop
  const elBottom = elTop + el.offsetHeight
  const viewTop = list.scrollTop
  const viewBottom = viewTop + list.clientHeight

  if (elTop < viewTop) list.scrollTop = elTop
  else if (elBottom > viewBottom) list.scrollTop = elBottom - list.clientHeight
}

/* ===========================================================
   Listeners globais / Lifecycle
=========================================================== */
onMounted(() => {
  document.addEventListener('click', onClickOutside, true)
  document.addEventListener('keydown', onKeydownGlobal)
})
onBeforeUnmount(() => {
  document.removeEventListener('click', onClickOutside, true)
  document.removeEventListener('keydown', onKeydownGlobal)
})

/* ===========================================================
   Reagir a mudanças em `options`
=========================================================== */
/**
 * Se a opção atualmente selecionada deixar de existir,
 * apenas limpamos o índice ativo (não emitimos alteração de v-model).
 */
watch(() => props.options, () => {
  if (!props.options.some(o => looselyEqual(o.id, props.modelValue))) {
    activeIndex.value = -1
  }
})
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — CustomSelect (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém os valores originais. Estruturado por seções para leitura rápida.
   ========================================================================== */

/* ========================= Wrapper ========================= */
/* Container do combobox (alinha dropdown relativo ao gatilho) */
.cs-wrap{
  position: relative;
  width: 100%;
  /* permite foco no listbox quando abre (se adicionado tabindex no dropdown) */
  outline: none;
}

/* ========================= Trigger ========================= */
/* Botão visual que imita um input de formulário */
.cs-input{
  width: 100%;
  padding: .66rem .95rem;
  border-radius: 8px;
  border: 1.2px solid #3b5998;
  background: #25447b;
  color: #fff;
  font-size: .97rem;
  text-align: left;
  outline: none;
  transition: border .19s, background .19s, box-shadow .18s;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
}

/* Realce no hover e quando aberto (estado .open) */
.cs-input:hover,
.cs-input.open{
  border-color: #3bc7ff;
  background: #295291;
  box-shadow: 0 0 0 3px rgba(60,193,255,.18);
}

/* Ícone "chevron" que gira ao abrir */
.cs-input .chev{
  width: 18px; height: 18px; fill: #9edcff; opacity:.8;
  transition: transform .18s ease;
}
.cs-input.open .chev{ transform: rotate(180deg); }

/* ========================= Dropdown ========================= */
/* Painel suspenso com borda, raio e sombra */
.cs-dropdown{
  position: absolute;
  left: 0;
  top: calc(100% + 6px);
  width: 100%;
  z-index: 1000;
  background: #213f70;
  border: 1px solid #385a93;
  border-radius: 10px;
  box-shadow: 0 8px 28px rgba(0,0,0,.28);
  overflow: hidden;
  outline: none; /* o foco visual já fica no trigger */
}

/* Cabeçalho do dropdown (usa placeholder como título) */
.cs-header{
  padding: .55rem .9rem;
  font-weight: 700;
  color: #ffffff;
  background: #233e6b;
}

/* ========================= Lista ========================= */
/* Listagem rolável com overscroll contido */
.cs-list{
  list-style: none;
  margin: 0;
  padding: 0;
  overflow-y: auto;
  overscroll-behavior: contain;
}

/* Scrollbar (WebKit) levemente personalizada */
.cs-list::-webkit-scrollbar{ width: 8px; }
.cs-list::-webkit-scrollbar-thumb{ background:#3b5ea1; border-radius:8px }
.cs-list::-webkit-scrollbar-track{ background: transparent }

/* ========================= Item ========================= */
/* Cada opção da lista: hover/focus/selecionado */
.cs-item{
  padding: .7rem .9rem;
  color: #e8f1ff;
  cursor: pointer;
  user-select: none;
  transition: background .12s ease;
}
.cs-item:hover{ background: #2a55a0; }
.cs-item.active{ background: #2a4f8e; }
.cs-item.focused{ outline: 2px solid rgba(60,193,255,.35); outline-offset:-2px }

/* ========================= Animação ========================= */
/* Apresentação/remoção do dropdown (leve elevação) */
.cs-pop-enter-from,
.cs-pop-leave-to{
  opacity: 0;
  transform: translateY(-4px) scale(.98);
}
.cs-pop-enter-active,
.cs-pop-leave-active{
  transition: all .14s ease-out;
}
</style>
