<!--
/// Projeto: Tecmise
/// Arquivo: components/EstudantesTable.vue
/// Responsabilidade: Tabela responsiva/listável de estudantes com ordenação acessível, formatação de campos e ações de edição/remoção.
/// Dependências principais: Vue 3 (Composition API), componente global/local `OrdenacaoIcon` (ícone da ordenação).
/// Pontos de atenção: `OrdenacaoIcon` não é importado no arquivo (assume registro global); `aria-sort` aplicado apenas nas colunas ordenáveis; veja Observações Técnicas ao final.
-->

<!--
  =====================================================================
  📄 EstudantesTable — Tabela responsiva de estudantes (otimizada)
  =====================================================================
  ✅ Mantém API:
     props: { clientes, anosTurmas, defaultAvatar }
     emits: [ 'ampliar-foto', 'editar', 'excluir' ]
  ✨ Melhorias:
     • Normalização de dados em computed (foto, cpf, data, anoNome)
     • Ordenação mais tolerante (vazios no fim; localeCompare pt-BR)
     • A11Y/Teclado: avatar com tabindex; Enter/Espaço ampliam
     • Formatação auxiliar: CPF/telefone/data
     • Estilo dos botões “Editar/Excluir” mais consistente com o app
-->

<template>
  <!--
    /// ============ Estrutura da Tabela ============
    - Container com rolagem (thead sticky).
    - Colunas ordenáveis: Nome, Email (teclado + aria-sort).
    - Ações por linha: Editar / Excluir.
  -->
  <div class="table-scroll expandido-tabela">
    <table class="clientes-table">
      <!-- =================== Cabeçalho =================== -->
      <thead>
        <tr>
          <!-- Nome (ordenável) -->
          <th
            scope="col"
            :class="['sortable', ordenacao.campo === 'nome' ? 'active' : '']"
            tabindex="0"
            role="button"
            aria-label="Ordenar por nome"
            :aria-sort="getAriaSort('nome')"
            @click="ordenarPor('nome')"
            @keydown.enter.prevent="ordenarPor('nome')"
            @keydown.space.prevent="ordenarPor('nome')"
          >
            Nome
            <OrdenacaoIcon v-if="ordenacao.campo === 'nome'" :crescente="ordenacao.crescente" />
          </th>

          <!-- Email (ordenável) -->
          <th
            scope="col"
            :class="['sortable', ordenacao.campo === 'email' ? 'active' : '']"
            tabindex="0"
            role="button"
            aria-label="Ordenar por e-mail"
            :aria-sort="getAriaSort('email')"
            @click="ordenarPor('email')"
            @keydown.enter.prevent="ordenarPor('email')"
            @keydown.space.prevent="ordenarPor('email')"
          >
            Email
            <OrdenacaoIcon v-if="ordenacao.campo === 'email'" :crescente="ordenacao.crescente" />
          </th>

          <th scope="col">CPF</th>
          <th scope="col">Data Nasc.</th>
          <th scope="col">Telefone</th>
          <th scope="col">Ano e Turma</th>
          <th scope="col" class="acoes-th">Ações</th>
        </tr>
      </thead>

      <!-- ===================== Corpo ===================== -->
      <tbody>
        <tr v-for="c in clientesOrdenados" :key="c.id">
          <td class="col-nome">
            <div class="nome-flex">
              <img
                :src="c.foto"
                class="estudante-foto-tabela"
                :alt="`Foto de ${c.nome || 'Estudante'}`"
                title="Clique para ampliar"
                tabindex="0"
                @click="emitirAmpliarFoto(c)"
                @keydown.enter.prevent="emitirAmpliarFoto(c)"
                @keydown.space.prevent="emitirAmpliarFoto(c)"
              />
              <span>{{ c.nome || '—' }}</span>
            </div>
          </td>

          <td class="center">{{ c.email || '—' }}</td>
          <td class="center">{{ c.cpfFmt || '—' }}</td>
          <td class="center">{{ c.dataFmt || '—' }}</td>
          <td class="center">{{ c.telFmt || '—' }}</td>
          <td class="center">{{ c.anoNome || '—' }}</td>

          <td class="center">
            <button
              class="action-btn edit"
              type="button"
              title="Editar"
              :aria-label="`Editar estudante ${c.nome || ''}`"
              @click="$emit('editar', c.raw)"
            >
              Editar
            </button>
            <button
              class="action-btn danger"
              type="button"
              title="Excluir"
              :aria-label="`Excluir estudante ${c.nome || ''}`"
              @click="$emit('excluir', c.raw)"
            >
              Excluir
            </button>
          </td>
        </tr>

        <!-- Vazio -->
        <tr v-if="clientesOrdenados.length === 0">
          <td colspan="7" class="empty-row">
            Nenhum estudante cadastrado para este Ano/Turma.
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>

<script setup>
/**
 * =====================================================================
 * 🧠 Script — API e Fluxo
 * =====================================================================
 * Objetivo:
 *  - Renderizar os estudantes normalizados (formatos prontos) e ordenados.
 *  - Permitir ordenação acessível (clique/teclado, aria-sort).
 *  - Emissão de eventos para ações de tabela (ampliar-foto, editar, excluir).
 *
 * Contratos:
 *  - Props:
 *      clientes: Array<{ id, nome, email, cpf, data_nascimento|dataNascimento, telefone, foto_url|fotoUrl, ano_id|anoTurmaId }>
 *      anosTurmas: Array<{ id:number, nome:string }>
 *      defaultAvatar: string
 *  - Emits:
 *      'ampliar-foto' ({ foto, nome, ano })
 *      'editar' (rawCliente)
 *      'excluir' (rawCliente)
 */

/// ============ Imports ============
import { computed, reactive } from 'vue'

/// ============ Props & Emits ============
const props = defineProps({
  clientes: { type: Array, required: true },
  anosTurmas: { type: Array, required: true },
  defaultAvatar: { type: String, default: '/default-avatar.png' }
})
const emit = defineEmits(['ampliar-foto', 'editar', 'excluir'])

/// ============ Helpers (formatação) ============

/**
 * Extrai dígitos de uma string (útil para CPF e telefone).
 * @param {string|number} v
 * @returns {string} somente dígitos
 */
const DIG = v => String(v || '').replace(/\D/g, '')

/**
 * Formata CPF no padrão XXX.XXX.XXX-YY.
 * Retorna somente dígitos se tamanho diferente de 11 (não lança).
 * @param {string} cpf
 * @returns {string}
 */
function formatarCpf(cpf) {
  const d = DIG(cpf)
  if (d.length !== 11) return d || ''
  return d.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, '$1.$2.$3-$4')
}

/**
 * Formata telefone como (DD) 99999-9999 com degradação progressiva.
 * @param {string} tel
 * @returns {string}
 */
function formatarTelefone(tel) {
  const d = DIG(tel)
  if (!d) return ''
  if (d.length <= 2) return `(${d}`
  if (d.length <= 7) return `(${d.slice(0,2)}) ${d.slice(2)}`
  return `(${d.slice(0,2)}) ${d.slice(2,7)}-${d.slice(7,11)}`
}

/**
 * Converte data ISO (YYYY-MM-DD[THH:mm:ss]) para DD/MM/YYYY.
 * Se já estiver em DD/MM/YYYY, retorna inalterado.
 * Em dados inesperados, devolve `String(data)` (sem lançar).
 * @param {string|Date} data
 * @returns {string}
 */
function formatarDataBrasileira(data) {
  if (!data) return ''
  if (/^\d{2}\/\d{2}\/\d{4}$/.test(data)) return data
  const iso = String(data).split('T')[0]
  const [y, m, d] = iso.split('-') || []
  if (!y || !m || !d) return String(data)
  return `${d}/${m}/${y}`
}

/**
 * Resolve o nome do ano/turma a partir do id.
 * @param {Array<{id:number,nome:string}>} anos
 * @param {number|string} id
 * @returns {string}
 */
function getAnoNome(anos, id) {
  const n = Number(id)
  return anos.find(a => a.id === n)?.nome || ''
}

/**
 * Obtém URL da foto do estudante com fallback.
 * @param {object} estudante
 * @param {string} fallback
 * @returns {string}
 */
function getFoto(estudante, fallback) {
  return estudante.fotoUrl || estudante.foto_url || fallback
}

/// ============ Normalização & Ordenação ============

/**
 * Normaliza a lista de clientes para exibição:
 * - nome/email diretos
 * - cpf/data/tel formatados
 * - anoNome resolvido via anosTurmas
 * - foto com fallback
 * - raw: referência ao objeto original
 */
const normalizados = computed(() =>
  (props.clientes || []).map(c => {
    const nome = c.nome || ''
    const email = c.email || ''
    const cpfFmt = formatarCpf(c.cpf)
    const dataFmt = formatarDataBrasileira(c.data_nascimento ?? c.dataNascimento)
    const telFmt = formatarTelefone(c.telefone)
    const anoNome = getAnoNome(props.anosTurmas, c.ano_id ?? c.anoTurmaId)
    const foto = getFoto(c, props.defaultAvatar)
    return { id: c.id, nome, email, cpfFmt, dataFmt, telFmt, anoNome, foto, raw: c }
  })
)

/** Estado de ordenação (campo atual + direção). */
const ordenacao = reactive({ campo: 'nome', crescente: true })

/**
 * Alterna o campo/direção de ordenação.
 * - Mesmo campo: inverte direção.
 * - Campo novo: seta crescente=true.
 * @param {'nome'|'email'} campo
 */
function ordenarPor(campo) {
  if (ordenacao.campo === campo) {
    ordenacao.crescente = !ordenacao.crescente
  } else {
    ordenacao.campo = campo
    ordenacao.crescente = true
  }
}

/**
 * Valor de aria-sort para acessibilidade.
 * @param {'nome'|'email'} campo
 * @returns {'none'|'ascending'|'descending'}
 */
function getAriaSort(campo) {
  if (ordenacao.campo !== campo) return 'none'
  return ordenacao.crescente ? 'ascending' : 'descending'
}

/**
 * Lista de clientes ordenada (cópia defensiva + sort estável o suficiente para UI):
 * - VAZIOS sempre ao final.
 * - localeCompare com 'pt' e sensitivity 'base' para acentos.
 */
const clientesOrdenados = computed(() => {
  const arr = [...normalizados.value]
  const dir = ordenacao.crescente ? 1 : -1

  arr.sort((a, b) => {
    const A = String(a[ordenacao.campo] || '').toLowerCase()
    const B = String(b[ordenacao.campo] || '').toLowerCase()

    if (!A && B) return 1
    if (!B && A) return -1

    return A.localeCompare(B, 'pt', { sensitivity: 'base' }) * dir
  })

  return arr
})

/// ============ Emits de Ações ============

/**
 * Emite evento para ampliar foto em contexto superior.
 * @param {{ foto:string, nome:string, ano:string, raw:any }} c
 */
function emitirAmpliarFoto(c) {
  emit('ampliar-foto', { foto: c.foto, nome: c.nome || 'Estudante', ano: c.anoNome })
}
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — EstudantesTable (organizado e documentado)
   -----------------------------------------------------------------------------
   Seções: Scroll, Tabela, Cabeçalho, Estados, Coluna Nome/Avatar, Ações.
   ========================================================================== */

/* === Scroll igual ao BuscarEstudante.vue === */
.table-scroll.expandido-tabela {
  max-width: 100vw;
  max-height: 440px;   /* mantém a mesma altura */
  overflow-y: auto;    /* idem */
  padding-right: 6px;  /* mesmo respiro do modal */

  /* Firefox */
  scrollbar-width: thin;
  scrollbar-color: #2f5fa1 #112542; /* thumb / track */
}

/* WebKit */
.table-scroll.expandido-tabela::-webkit-scrollbar { width: 8px; }
.table-scroll.expandido-tabela::-webkit-scrollbar-track {
  background: #112542;
  border-radius: 8px;
}
.table-scroll.expandido-tabela::-webkit-scrollbar-thumb {
  background: #2f5fa1;
  border-radius: 8px;
}
.table-scroll.expandido-tabela::-webkit-scrollbar-thumb:hover {
  background: #3a74c6;
}

/* ===== Tabela base ===== */
.clientes-table { width: 100%; border-collapse: collapse; font-size: 1.02rem; }
.clientes-table th, .clientes-table td {
  padding: 12px;
  border-bottom: 1.5px solid #24548e;
  color: #fff;
}

/* Cabeçalho sticky */
.clientes-table thead th {
  background: #274b7c;
  color: #ffffff;
  font-weight: 600;
  position: sticky; top: 0; z-index: 10; user-select: none;
}

/* Indicadores de ordenação (cursor e ênfase) */
.sortable { cursor: pointer; }
.active { color: #42bfff; text-decoration: underline; }

/* Hover linha */
.clientes-table tbody tr:hover { background: rgba(80,180,255,0.10); }

/* Estado vazio */
.empty-row { text-align: center; color: #fff; font-style: italic; }

/* ===== Coluna Nome + avatar ===== */
.col-nome .nome-flex { display: flex; align-items: center; gap: 10px; }

/* Avatar clicável (abre modal) com feedback de hover/foco */
.estudante-foto-tabela{
  width: 34px; height: 34px; border-radius: 50%; object-fit: cover;
  border: 2px solid #3bc7ff; background: #193255; cursor: pointer;
  transition: transform .13s, box-shadow .13s;
}
.estudante-foto-tabela:hover{ transform: scale(1.1); }
.estudante-foto-tabela:focus{ outline: none; box-shadow: 0 0 0 3px rgba(60,193,255,.28); }

/* Auxiliares */
.center { text-align: center; }
.acoes-th { text-align: center; min-width: 150px; }

/* ===== Botões de ação (padronizados) ===== */
.action-btn {
  border: none;
  border-radius: 7px;
  font-weight: 600;
  cursor: pointer;
  padding: 0.62rem 1.09rem;
  font-size: 1.01rem;
  margin: 0 4px;
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s;
}

/* Editar = mesmo estilo do botão Salvar (azul gradiente) */
.action-btn.edit {
  background: linear-gradient(90deg, #32e0ff 30%, #2956a6 100%);
  color: #fff;
  background-size: 200% 100%;
  background-position: 0 0;
  box-shadow: 0 6px 16px rgba(50,224,255,.15);
}
.action-btn.edit:hover {
  transform: translateY(-1px) scale(1.02);
  filter: brightness(1.06);
  background-position: 100% 0;
  box-shadow: 0 10px 24px rgba(50,224,255,.28);
}

/* Excluir = vermelho (perigo) */
.action-btn.danger {
  background: #2b334b;
  color: #f64f61;
  box-shadow: 0 6px 16px rgba(15,25,45,.25);
}
.action-btn.danger:hover {
  background: #ff5b5b;
  color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255,91,91,.25);
}
</style>
