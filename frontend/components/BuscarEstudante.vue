<!--
/// Projeto: Tecmise
/// Arquivo: components/BuscarEstudante.vue
/// Responsabilidade: Modal para busca rápida de estudantes por nome/e-mail (lista local), com debounce leve e lista rolável.
/// Dependências principais: Vue 3 (refs, computed, defineExpose, onBeforeUnmount), <transition>.
/// Pontos de atenção: sem ARIA/role de diálogo, sem trap de foco/ESC; debounce não afeta o filtro (ver Observações Técnicas).
-->

<!--
/// Projeto: Tecmise
/// Arquivo: components/BuscarEstudante.vue
/// Responsabilidade: Modal para busca rápida de estudantes por nome ou e-mail (lista local).
/// Dependências principais: Vue 3 (refs, computed, defineExpose, onBeforeUnmount), <transition>.
/// Pontos de atenção: "Debounce" atual não é efetivo para o filtro; não há A11Y de diálogo (role/aria); sem trap de foco; ver "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - Sem constantes. Usa setTimeout para atraso leve na digitação.
///
/// ============ Tipos & Interfaces ============
/// - Espera-se que cada item em `alunos` tenha: { id, nome, email, ano_id? | anoTurmaId? }.
/// - Espera-se que cada item em `anosTurmas` tenha: { id:number, nome:string }.
///
/// ============ Variáveis de Módulo ============
/// - show (visibilidade do modal), term (termo de busca), timer `t` (debounce).
///
/// ============ Funções Públicas ============
/// - open(): abre o modal; close(): fecha e limpa o termo; expostas via defineExpose.
///
/// ============ Funções Internas (helpers) ============
/// - onType(): atraso leve após digitar; results (computed): filtra por nome/email; anoTurmaNome(): resolve rótulo.
///
/// ============ Inicialização/Bootstrap ============
/// - Limpa o timer pendente em onBeforeUnmount().
-->

<template>
  <!--
    =====================================================================
    🔎 BuscarEstudante — Estrutura & UX
    =====================================================================

    🧭 Fluxo
      <transition name="modal">
        <div.modal-bg v-if="show" @click.self="close">
          <div.modal-card @click.stop>
            <h3.modal-title>Buscar Estudante</h3>
            <input.input-busca v-model="term" @input="onType" ... />
            <div.result-wrap>
              <ul.result-list v-if="results.length" :class="{scroll: results.length > 4}">
                <li.item-busca v-for="aluno in results">
                  <strong>{{ aluno.nome }}</strong>
                  <span.email>{{ aluno.email }}</span>
                  <span.ano>(Ano e Turma: {{ anoTurmaNome(...) || '—' }})</span>
                </li>
              </ul>
              <p.empty v-else>Nenhum estudante encontrado.</p>
            </div>
            <div.modal-btns>
              <button.btn-fechar @click="close">Fechar</button>
            </div>
          </div>
        </div>
      </transition>

    ♿ Acessibilidade
      - Estrutura visual de modal, porém sem atributos ARIA/role; ver TODO em "⚠ Observações Técnicas".
  -->
  <transition name="modal">
    <div v-if="show" class="modal-bg" @click.self="close">
      <div class="modal-card" @click.stop>
        <h3 class="modal-title">Buscar Estudante</h3>

        <!-- Campo de busca (debounce leve no input) -->
        <input
          v-model="term"
          type="text"
          class="input-busca"
          placeholder="Digite nome ou email do estudante"
          @input="onType"
          autocomplete="off"
          spellcheck="false"
        />

        <!-- Resultados -->
        <div v-if="term.trim().length > 0" class="result-wrap">
          <template v-if="results.length">
            <ul class="result-list" :class="{ scroll: results.length > 4 }">
              <li v-for="aluno in results" :key="aluno.id" class="item-busca">
                <strong>{{ aluno.nome }}</strong>
                <span class="email">{{ aluno.email }}</span>
                <span class="ano">
                  (Ano e Turma: {{ anoTurmaNome(aluno.ano_id ?? aluno.anoTurmaId) || '—' }})
                </span>
              </li>
            </ul>
          </template>
          <p v-else class="empty">Nenhum estudante encontrado.</p>
        </div>

        <!-- Botão Fechar (mesmo estilo do Cancelar padronizado) -->
        <div class="modal-btns">
          <button type="button" class="btn-fechar" @click="close">Fechar</button>
        </div>
      </div>
    </div>
  </transition>
</template>

<script setup>
import { ref, computed, defineExpose, onBeforeUnmount } from 'vue'

/**
 * =====================================================================
 * 🧠 API do Componente
 * =====================================================================
 * Props: listas já carregadas pelo pai (sem I/O aqui).
 * - alunos: Array<{ id, nome, email, ano_id? | anoTurmaId? }>
 * - anosTurmas: Array<{ id:number, nome:string }>
 */
const props = defineProps({
  alunos: { type: Array, default: () => [] },
  anosTurmas: { type: Array, default: () => [] }
})

/* /// ============ Variáveis de Módulo ============ */
/** Controle de visibilidade do modal. */
const show = ref(false)
/** Termo digitado (matriz do filtro). */
const term = ref('')

/* /// ============ Funções Públicas ============ */
/**
 * Abre o modal.
 * Side effects: altera `show` para true.
 */
function open () { show.value = true }

/**
 * Fecha o modal e limpa o termo.
 * Side effects: `show=false` e `term=''`.
 */
function close () { show.value = false; term.value = '' }

/** Exposição pública da mini-API (para o pai usar via ref). */
defineExpose({ open, close })

/* /// ============ Debounce leve de digitação ============ */
/**
 * Observação: o “debounce” atual apenas reatribui `term` após ~140ms,
 * mas como `v-model` já atualiza imediatamente, o filtro reage no ato.
 * Mantido por compatibilidade visual de digitação.
 */
let t = null
function onType () {
  clearTimeout(t)
  const v = term.value
  t = setTimeout(() => { term.value = v }, 140)
}
onBeforeUnmount(() => clearTimeout(t))

/* /// ============ Filtro computado (nome/email) ============ */
/**
 * Lista filtrada por `term` (case-insensitive).
 * Regras:
 * - trim() nas bordas e includes() para substring em nome/email.
 */
const results = computed(() => {
  const q = term.value.trim().toLowerCase()
  if (!q) return []
  return (props.alunos || []).filter(a =>
    (a?.nome && a.nome.toLowerCase().includes(q)) ||
    (a?.email && a.email.toLowerCase().includes(q))
  )
})

/* /// ============ Helper: resolve Ano/Turma ============ */
/**
 * Retorna o nome do ano/turma a partir do id.
 * @param {string|number|undefined|null} id
 * @returns {string} nome ou '' se não encontrado
 */
function anoTurmaNome (id) {
  const item = (props.anosTurmas || []).find(a => a.id === Number(id))
  return item?.nome || ''
}

/* TODOs (não implementados, apenas documentados):
 * - A11Y do modal: role="dialog", aria-modal="true", aria-labelledby/label, foco inicial no título/botão.
 * - Trap de foco dentro do modal e fechamento via tecla ESC.
 * - Debounce real: separar `term` (raw) de `debouncedTerm` para filtrar apenas após o atraso.
 * - Virtualização de resultados em listas muito grandes.
 */
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — BuscarEstudante (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém as mesmas regras/valores do original. Organização por seções e
   indentação consistente para leitura e manutenção.
   ========================================================================== */

/* ------- Overlay ------- */
/* Backdrop translúcido cobrindo a viewport e centralizando o card */
.modal-bg {
  position: fixed;
  inset: 0;
  background: rgba(23, 40, 64, .78);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 9999;
}

/* ------- Card ------- */
/* Cartão com largura fluida, sombra e animação de entrada */
.modal-card {
  background: #183765;
  border-radius: 18px;
  width: min(560px, 92vw);
  padding: 28px;
  text-align: center;
  box-shadow: 0 18px 60px #0c193a66;
  animation: pop .28s ease;
  max-height: 86vh;
  overflow: auto;
}

/* Pop-in do card ao abrir */
@keyframes pop {
  from { transform: scale(.95); opacity: 0; }
  to   { transform: scale(1);   opacity: 1; }
}

/* Título do modal */
.modal-title {
  color: #32e0ff;
  font-size: 1.5rem;
  font-weight: 800;
  margin-bottom: 18px;
}

/* ------- Input ------- */
/* Campo de busca com realce de foco */
.input-busca {
  width: 100%;
  height: 52px;
  border-radius: 12px;
  border: 1.7px solid #2b66a8;
  background: #224477;
  color: #e6f7ff;
  font-size: 1.06rem;
  padding: 0 16px;
  outline: none;
  transition: border .15s, background .15s, box-shadow .18s;
}

.input-busca::placeholder {
  color: #ffffff;
  opacity: 1;
}

.input-busca:focus {
  border-color: #35afff;
  background: #1d335c;
  box-shadow: 0 0 0 3px rgba(60, 193, 255, .18);
}

/* ------- Resultados ------- */
.result-wrap {
  margin-top: 18px;
}

/* Lista de resultados vertical, centralizada */
.result-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 10px;
  align-items: center;
}

/* Ativa rolagem com altura máxima e ajuste de scrollbar (WebKit) */
.result-list.scroll {
  max-height: 360px;
  overflow-y: auto;
  padding-right: 6px;
}

.result-list.scroll::-webkit-scrollbar {
  width: 8px;
}

.result-list.scroll::-webkit-scrollbar-track {
  background: #112542;
  border-radius: 8px;
}

.result-list.scroll::-webkit-scrollbar-thumb {
  background: #2f5fa1;
  border-radius: 8px;
}

.result-list.scroll::-webkit-scrollbar-thumb:hover {
  background: #3a74c6;
}

/* Item individual (cartão compacto) */
.item-busca {
  width: 100%;
  max-width: 420px;
  background: #162a4a;
  border-radius: 12px;
  padding: 14px 16px;
  color: #fff;
  box-shadow: 0 1px 8px #0c1d3b33;
  display: flex;
  flex-direction: column;
  gap: 4px;
  align-items: center;
  text-align: center;
}

.item-busca strong {
  color: #6fe2ff;
  font-size: 1.08rem;
}

.item-busca .email {
  color: #96e9ff;
}

.item-busca .ano {
  color: #ffffff;
  font-size: .85rem;
}

/* Mensagem de vazio */
.empty {
  color: #de5656;
  margin-top: 8px;
}

/* ------- Botões (mesmo estilo do Cancelar padronizado) ------- */
.modal-btns {
  display: flex;
  justify-content: center;
  margin-top: 22px;
}

/* Botão de fechar com hover/focus/active */
.btn-fechar {
  padding: .62rem 1.09rem;
  border-radius: 7px;
  border: none;
  font-size: 1rem;
  font-weight: 700;
  background: #2b334b;
  color: #f64f61;
  cursor: pointer;
  transition: transform .16s, background .18s, color .18s, box-shadow .16s, filter .16s;
  box-shadow: 0 6px 16px rgba(15, 25, 45, .25);
}

.btn-fechar:hover,
.btn-fechar:focus-visible {
  background: #ff5b5b;
  color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255, 91, 91, .25);
  outline: none;
}

.btn-fechar:active {
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
}

/* ------- Transição ------- */
/* Integração com <transition name="modal">: fade de opacidade */
.modal-enter-active,
.modal-leave-active {
  transition: opacity .18s ease;
}

.modal-enter-from,
.modal-leave-to {
  opacity: 0;
}
</style>
