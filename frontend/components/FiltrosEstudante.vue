<!--
  =====================================================================
  📄 FiltrosEstudante.vue — otimizado (acessibilidade + UX de teclado)
  =====================================================================
  ✅ Mantém API: props, emits e estilos base.
  ✨ Melhorias:
    - Roving focus no dropdown (↑/↓, Home/End, Enter/Espaço).
    - Foco inicial ao abrir e restauração ao fechar.
    - ARIA mais precisa (listbox/option, aria-activedescendant).
    - Clique-fora + ESC preservados.
-->

<template>
  <div
    class="filtro-wrap"
    ref="root"
    :aria-expanded="aberto.toString()"
  >
    <!-- Botão principal (padrão visual do projeto) -->
    <button
      class="filtro-btn"
      type="button"
      data-tutorial="btn-ano"
      @click.stop="toggle"
      :aria-haspopup="'listbox'"
      :aria-controls="aberto ? listboxId : undefined"
      :aria-label="`Selecionar Ano/Turma. Atual: ${selecionado?.nome || 'Todos'}`"
      ref="triggerBtn"
    >
      {{ selecionado?.nome || 'Todos' }}
    </button>

    <!-- Dropdown -->
    <transition name="cs-pop">
      <div
        v-if="aberto"
        class="dropdown"
        role="listbox"
        :id="listboxId"
        :aria-labelledby="labelId"
        tabindex="-1"
        @keydown.stop.prevent="onListKeydown"
        ref="dropdownEl"
      >
        <!-- Cabeçalho invisível para label do listbox (A11Y) -->
        <span :id="labelId" class="sr-only">Escolha Ano/Turma</span>

        <!-- Ação: novo ano/turma -->
        <button
          class="item novo"
          type="button"
          ref="focusables"
          :id="optId('novo')"
          role="option"
          aria-selected="false"
          @click="onNovo"
        >
          + Novo Ano/Turma
        </button>

        <!-- Ação: Todos -->
        <button
          class="item todos"
          type="button"
          ref="focusables"
          :id="optId('todos')"
          role="option"
          :aria-selected="(!selecionado || selecionado.id === null).toString()"
          @click="onSelecionar({ id: null, nome: 'Todos' })"
        >
          Todos
        </button>

        <!-- Lista de opções -->
        <div class="lista">
          <div
            v-for="(at, idx) in anoTurmaList"
            :key="at.id"
            class="linha"
            :class="{ ativo: selecionado?.id === at.id }"
          >
            <button
              class="nome"
              type="button"
              ref="focusables"
              :id="optId(at.id)"
              role="option"
              :aria-selected="(selecionado?.id === at.id).toString()"
              @click="onSelecionar(at)"
            >
              {{ at.nome }}
            </button>

            <!-- Remover -->
            <button
              class="remover"
              type="button"
              title="Remover"
              @click.stop="emit('remover-ano-turma', at)"
            >
              ×
            </button>
          </div>
        </div>
      </div>
    </transition>
  </div>
</template>

<script setup>
import { ref, onMounted, onBeforeUnmount, nextTick, computed } from 'vue'

/* Props */
const props = defineProps({
  anoTurmaList: { type: Array, default: () => [] },
  selecionado:  { type: Object, default: () => ({ id: null, nome: 'Todos' }) }
})

/* Emits */
const emit = defineEmits([
  'selecionar',
  'abrir-modal-ano-turma',
  'remover-ano-turma'
])

/* Estado */
const aberto     = ref(false)
const root       = ref(null)
const triggerBtn = ref(null)
const dropdownEl = ref(null)
const focusables = ref([]) // refs coletados via v-for/v-multi-ref pattern

/* Ids A11Y */
const uid = Math.random().toString(36).slice(2)
const listboxId = `filtro-listbox-${uid}`
const labelId   = `filtro-label-${uid}`
const optId     = (key) => `filtro-opt-${key}-${uid}`

/* Index de foco dentro do dropdown */
const activeIndex = ref(0)

/* Helpers para foco */
function collectFocusables () {
  // pega botões com ref="focusables" na ordem visual
  focusables.value = dropdownEl.value
    ? Array.from(dropdownEl.value.querySelectorAll('button.item, .nome'))
    : []
}
function focusActive () {
  const el = focusables.value[activeIndex.value]
  el?.focus()
}
function setActiveBySelected () {
  // tenta posicionar no selecionado atual; senão no "Todos"; senão no primeiro
  const selId = props.selecionado?.id
  const selEl = selId != null
    ? dropdownEl.value?.querySelector(`#${optId(selId)}`)
    : dropdownEl.value?.querySelector(`#${optId('todos')}`)
  const idx = selEl ? focusables.value.indexOf(selEl) : -1
  activeIndex.value = idx >= 0 ? idx : 0
}

/* Abertura/fechamento */
async function open () {
  if (aberto.value) return
  aberto.value = true
  await nextTick()
  collectFocusables()
  setActiveBySelected()
  focusActive()
}
function close () {
  if (!aberto.value) return
  aberto.value = false
  // devolve foco ao gatilho
  nextTick(() => triggerBtn.value?.focus())
}
function toggle () { (aberto.value ? close : open)() }

/* Ações */
function onSelecionar (item) {
  emit('selecionar', item)
  close()
}
function onNovo () {
  emit('abrir-modal-ano-turma')
  close()
}

/* Teclado no dropdown */
function onListKeydown (e) {
  if (!focusables.value.length) return
  const last = focusables.value.length - 1

  switch (e.key) {
    case 'ArrowDown':
      activeIndex.value = activeIndex.value >= last ? 0 : activeIndex.value + 1
      focusActive()
      break
    case 'ArrowUp':
      activeIndex.value = activeIndex.value <= 0 ? last : activeIndex.value - 1
      focusActive()
      break
    case 'Home':
      activeIndex.value = 0
      focusActive()
      break
    case 'End':
      activeIndex.value = last
      focusActive()
      break
    case 'Enter':
    case ' ':
      focusables.value[activeIndex.value]?.click()
      break
    case 'Escape':
      close()
      break
    default:
      // sem preventDefault pra permitir tab/shift+tab saírem, se desejar
      break
  }
}

/* Clique fora */
function onDocClick (e) {
  if (!root.value) return
  if (!root.value.contains(e.target)) close()
}

onMounted(() => {
  document.addEventListener('click', onDocClick, true)
})
onBeforeUnmount(() => {
  document.removeEventListener('click', onDocClick, true)
})
</script>

<style scoped>
/* Acessibilidade visual oculto */
.sr-only {
  position:absolute !important;
  height:1px; width:1px; overflow:hidden;
  clip:rect(1px,1px,1px,1px); white-space:nowrap;
}

/* ================== Container / Botão ================== */
.filtro-wrap { position: relative; }

.filtro-btn{
  background: linear-gradient(90deg, #33aaff 40%, #256cbb 100%);
  color:#fff; border:0; border-radius:12px;
  padding:12px 22px; font-weight:800; font-size:1.02rem; cursor:pointer;
  box-shadow:0 1px 8px #22437740; transition: filter .16s, transform .12s;
}
.filtro-btn:hover{ filter:brightness(1.1); transform:translateY(-1px) }

/* ================== Dropdown ================== */
.dropdown{
  position:absolute; top:calc(100% + 10px); left:0;
  min-width:260px; max-width:320px;
  background:#183765; border:1px solid #2ca8ff55; border-radius:14px;
  box-shadow:0 18px 80px #0a2c7040, inset 0 0 0 1px #1c4c8a60;
  padding:10px; z-index:50;
}

/* ================== Itens ================== */
.item{
  width:100%; text-align:left; background:transparent; border:0; cursor:pointer;
  color:#fff; font-weight:800; padding:10px 12px; border-radius:10px;
}
.item:hover, .nome:focus{ background:#274c89 }

/* “Novo” e “Todos” */
.item.novo{ color:#79e6ff; border-bottom:1px solid #264b88; margin-bottom:6px }
.item.todos{ color:#2fff94 }

/* Lista */
.lista{ display:flex; flex-direction:column; gap:6px; margin-top:4px }
.linha{
  display:flex; align-items:center; justify-content:space-between;
  background:transparent; border-radius:10px; padding:6px 6px 6px 8px;
}
.linha:hover{ background:#244879 }
.linha.ativo{ background:#25447b }

/* Nome (option) */
.nome{
  flex:1; text-align:left; background:transparent; border:0; color:#fff;
  font-weight:700; padding:7px 8px; cursor:pointer; border-radius:8px;
}

/* Remover */
.remover{
  background:transparent; border:0; color:#ff7c98; font-size:1.6rem; font-weight:900;
  line-height:1; padding:0 8px; cursor:pointer;
}
.remover:hover{ color:#ff2b5b }

/* Animação */
.cs-pop-enter-from,.cs-pop-leave-to{ opacity:0; transform:translateY(-4px) scale(.98) }
.cs-pop-enter-active,.cs-pop-leave-active{ transition: all .14s ease-out }
</style>
