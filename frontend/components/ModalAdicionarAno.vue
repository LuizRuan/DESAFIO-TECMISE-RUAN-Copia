<!--
/// Projeto: Tecmise
/// Arquivo: components/ModalAdicionarAno.vue
/// Responsabilidade: Modal simples para criar um novo "Ano e Turma", com foco automático, validação mínima e interação por teclado (Enter/Escape).
/// Dependências principais: Vue (Composition API), DOM Events (keydown), CSS Transitions.
/// Pontos de atenção: acessibilidade (focus trap ausente), ID ARIA estático, listener global de ESC, z-index do overlay.
///
/// Exemplo mínimo de uso:
///   <ModalAdicionarAno
///     :show="mostrarModalAno"
///     :nome="nomeSugerido"         // opcional: string para iniciar o input
///     @salvar="(valor)=>criarAnoTurma(valor)"
///     @cancelar="mostrarModalAno=false"
///   />
-->

<template>
  <!-- ============ Overlay + Card do Modal ============ -->
  <transition name="modal">
    <div
      v-if="show"
      class="modal-bg"
      role="dialog"
      aria-modal="true"
      aria-labelledby="modal-adicionar-ano-title"
      @click.self="onClose"
      @keydown.esc.prevent="onClose"
    >
      <div class="modal-card" @click.stop>
        <h3 id="modal-adicionar-ano-title" class="modal-title">
          Adicionar Novo Ano/Turma
        </h3>

        <!-- Campo principal com foco automático -->
        <input
          ref="inputEl"
          v-model="inputNome"
          type="text"
          class="input-ano"
          placeholder="Ex: 8º A"
          autocomplete="off"
          @keyup.enter="emitSalvar"
        />

        <!-- Ações -->
        <div class="modal-btns">
          <button
            class="btn-salvar"
            type="button"
            :disabled="!canSalvar"
            @click="emitSalvar"
          >
            Salvar
          </button>
          <button class="btn-cancelar" type="button" @click="emitCancelar">
            Cancelar
          </button>
        </div>
      </div>
    </div>
  </transition>
</template>

<script setup>
/*
/// ============ Configurações & Constantes ============
*/
import { ref, watch, computed, nextTick, onMounted, onBeforeUnmount } from 'vue'

/*
/// ============ Props & Emits ============
/// Props:
/// - show: controla a visibilidade do modal.
/// - nome: valor inicial opcional para o campo.
/// Emits:
/// - salvar(valor:string): ao confirmar criação (valor já trimado e não-vazio).
/// - cancelar(): ao cancelar/fechar sem salvar.
*/
const props = defineProps({
  show: Boolean,
  nome: String
})
const emit = defineEmits(['salvar', 'cancelar'])

/*
/// ============ Estado do Módulo ============
*/
/** Valor do input local (buffer editável). */
const inputNome = ref(props.nome || '')
/** Ref do elemento de input para aplicar foco. */
const inputEl = ref(null)

/*
/// ============ Computeds ============
*/
/**
 * `canSalvar`: habilita o botão de salvar quando há texto não-vazio (trim).
 * @returns {boolean}
 */
const canSalvar = computed(() => (inputNome.value || '').trim().length > 0)

/*
/// ============ Watchers ============
*/
/**
 * Sincroniza o input local quando `props.nome` mudar.
 * Não valida; apenas faz fallback para string vazia.
 */
watch(() => props.nome, v => { inputNome.value = v || '' })

/**
 * Ao abrir o modal (`show === true`):
 * - Limpa o input (zera o campo).
 * - Aguarda o próximo tick e foca o input principal.
 */
watch(() => props.show, async v => {
  if (v) {
    inputNome.value = ''
    await nextTick()
    inputEl.value?.focus()
  }
})

/*
/// ============ Funções Públicas ============
*/
/**
 * Emite 'salvar' com o valor do campo (trimado) quando válido.
 * Reseta o input após emitir (estado limpo para próxima abertura).
 */
function emitSalvar () {
  const v = (inputNome.value || '').trim()
  if (!v) return
  emit('salvar', v)
  inputNome.value = ''
}

/**
 * Emite 'cancelar' e reseta o estado local.
 */
function emitCancelar () {
  inputNome.value = ''
  emit('cancelar')
}

/**
 * Handler de fechamento genérico (usar em clique fora/ESC).
 * Encaminha para `emitCancelar` para garantir limpeza de estado.
 */
function onClose () {
  emitCancelar()
}

/*
/// ============ Inicialização/Bootstrap ============
/// Listener global de ESC para casos em que o overlay não está focado.
/// Mantém comportamento idêntico ao @keydown.esc do template (fallback).
*/
function onKeyDown(e){ if(e.key === 'Escape' && props.show) onClose() }
onMounted(()=> document.addEventListener('keydown', onKeyDown))
onBeforeUnmount(()=> document.removeEventListener('keydown', onKeyDown))
</script>

<style scoped>
/* =========================================================
   Overlay
========================================================= */
.modal-bg{
  position: fixed;
  inset: 0;
  z-index: 99;
  background: rgba(23,40,64,.78);
  display: flex;
  align-items: center;
  justify-content: center;
}

/* =========================================================
   Card
========================================================= */
.modal-card{
  background:#183765;
  border-radius:15px;
  width:min(92vw,480px);
  box-shadow:0 12px 50px #16213a42;
  text-align:center;
  padding:2.1rem 2rem 1.6rem;
  animation: pop .28s cubic-bezier(.24,.7,.41,.99);
}
@keyframes pop{ from{opacity:0; transform:scale(.94)} to{opacity:1; transform:scale(1)} }

.modal-title{
  color:#3bc7ff;
  font-weight:700;
  font-size:1.16rem;
  margin-bottom:17px;
}

/* =========================================================
   Input
========================================================= */
.input-ano{
  width:100%;
  box-sizing:border-box;
  padding:.57rem 1rem;
  margin-bottom:14px;
  border-radius:8px;
  border:1.2px solid #3b5998;
  background:#25447b;
  color:#fff;
  font-size:.97rem;
  outline:none;
  transition:border .19s, background .19s, box-shadow .18s;
}
.input-ano::placeholder{ color:#ffffff; }
.input-ano:focus{
  border-color:#3bc7ff;
  background:#295291;
  box-shadow:0 0 0 3px rgba(60,193,255,.18);
}

/* =========================================================
   Botões (padrão do projeto)
========================================================= */
.modal-btns{
  display:flex;
  gap:12px;
  justify-content:center;
  margin-top:6px;
}

/* Salvar: gradiente com animação e estados */
.btn-salvar{
  padding:.62rem 1.09rem;
  border-radius:7px;
  border:none;
  font-size:1.01rem;
  font-weight:600;
  cursor:pointer;
  background:linear-gradient(90deg,#32e0ff 30%, #2956a6 100%);
  color:#fff;
  background-size:200% 100%;
  background-position:0 0;
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s;
  box-shadow:0 6px 16px rgba(50,224,255,.15);
}
.btn-salvar:hover:not([disabled]),
.btn-salvar:focus-visible:not([disabled]){
  transform: translateY(-1px) scale(1.02);
  filter: brightness(1.06);
  background-position:100% 0;
  box-shadow:0 10px 24px rgba(50,224,255,.28);
  outline:none;
}
.btn-salvar:active:not([disabled]){
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
  box-shadow:0 4px 12px rgba(50,224,255,.2);
}
.btn-salvar[disabled]{
  opacity:.65;
  cursor:not-allowed;
  filter:none;
  transform:none;
  box-shadow:none;
}

/* Cancelar: cinza -> vermelho */
.btn-cancelar{
  padding:.62rem 1.09rem;
  border-radius:7px;
  border:none;
  font-size:1.01rem;
  font-weight:600;
  cursor:pointer;
  background:#2b334b;
  color:#f64f61;
  transition: transform .16s, background .18s, color .18s, box-shadow .16s;
  box-shadow:0 6px 16px rgba(15,25,45,.25);
}
.btn-cancelar:hover,
.btn-cancelar:focus-visible{
  background:#ff5b5b;
  color:#fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255,91,91,.25);
  outline:none;
}
.btn-cancelar:active{
  transform: translateY(0) scale(.98);
}
</style>
