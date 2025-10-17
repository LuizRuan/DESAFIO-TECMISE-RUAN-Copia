<!--
/// Projeto: Tecmise
/// Arquivo: components/AmpliarFotoModal.vue
/// Responsabilidade: Modal simples para exibir a foto do estudante em tamanho ampliado com nome e ano.
/// Dependências principais: Vue 3 (<script setup>, defineProps/defineEmits), Transitions do Vue.
/// Pontos de atenção: Não há trap de foco; fechamento só por click fora ou botão; rolagem de fundo não é bloqueada; ver "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - Sem constantes. Nome das classes CSS segue padrão do projeto (modal-*, btn-*).

/// ============ Tipos & Interfaces ============
/// - Props (JS): { show: Boolean, foto: String, nome: String, ano?: String }.

/// ============ Variáveis de Módulo ============
/// - Sem estado local além de props; comunicação via emit('fechar').

/// ============ Funções Públicas ============
/// - fechar(): emite evento de fechamento para o componente pai.

/// ============ Funções Internas (helpers) ============
/// - Sem helpers adicionais.

/// ============ Inicialização/Bootstrap ============
/// - Sem efeitos colaterais em mount; render controlado por v-if="show".
-->

<template>
  <!--
    =====================================================================
    🖼️ AmpliarFotoModal — Estrutura & A11Y
    =====================================================================

    ♿ Acessibilidade
    - <transition name="modal">: classes .modal-enter-*/.modal-leave-* (escopo local).
    - <div.modal-bg role="dialog" aria-modal="true" tabindex="-1">: container focável.
    - aria-label fornece descrição do conteúdo do modal (foto ampliada do estudante).
    - Clique no backdrop (modal-bg) fecha o modal; clique dentro do card é ignorado.

    🧭 Estrutura
      <transition>
        <div.modal-bg v-if="show" @click.self="fechar">
          <div.modal-ampliada-card @click.stop>
            <img.foto-ampliada>
            <div.info-ampliada> [nome/ano] </div>
            <div.modal-btns> [fechar] </div>
          </div>
        </div>
      </transition>
  -->
  <transition name="modal">
    <div
      v-if="show"
      class="modal-bg"
      @click.self="fechar"
      role="dialog"
      aria-modal="true"
      tabindex="-1"
      aria-label="Foto ampliada do estudante"
    >
      <div class="modal-ampliada-card" @click.stop>
        <!-- Foto -->
        <img :src="foto" class="foto-ampliada" :alt="`Foto ampliada de ${nome}`" />

        <!-- Infos -->
        <div class="info-ampliada">
          <strong>{{ nome }}</strong>
          <span v-if="ano" class="ano-texto">{{ ano }}</span>
        </div>

        <!-- Ações -->
        <div class="modal-btns">
          <button type="button" class="btn-cancelar" @click="fechar">Fechar</button>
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
    - Exibir uma imagem ampliada com contexto (nome/ano) dentro de um modal leve.
    - Encerrar via backdrop (click fora) ou botão "Fechar".
  Contratos:
    - Props:
      - show: boolean    → controla exibição do modal.
      - foto: string     → URL/asset da imagem do estudante.
      - nome: string     → nome do estudante (mostrado em destaque).
      - ano:  string?    → ano/etapa (opcional).
    - Emits:
      - 'fechar'         → sinaliza ao pai que o modal deve ser ocultado.
*/

/** Declaração de propriedades aceitas pelo componente. */
const props = defineProps({
  show: Boolean,
  foto: String,
  nome: String,
  ano: String
})

/** Eventos emitidos para o componente pai. */
const emit = defineEmits(['fechar'])

/**
 * Fecha o modal emitindo o evento "fechar".
 * Efeitos colaterais: nenhum local; controle de visibilidade é do pai.
 * Exemplo: <AmpliarFotoModal @fechar="show = false" />
 */
function fechar () { emit('fechar') }

/* TODOs (não implementados aqui para não alterar comportamento):
 * - A11Y: focar automaticamente o card/botão ao abrir (focus management).
 * - A11Y: suportar tecla ESC para fechar.
 * - UX: bloquear rolagem do body quando o modal estiver aberto.
 * - A11Y: avaliar aria-labelledby com heading no card (em vez de aria-label no container).
 */
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — AmpliarFotoModal (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém as mesmas regras/valores do original. Apenas organizado por seções,
   com comentários e indentação consistente.
   ========================================================================== */

/* /// ============ Overlay/Backdrop ============ */
/* Camada escura translúcida que cobre a tela inteira e centra o card */
.modal-bg {
  position: fixed;
  inset: 0;
  background: rgba(12, 22, 36, 0.79);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 9999;
}

/* /// ============ Card (container do conteúdo) ============ */
/* Cartão com raio, sombra e animação leve de pop */
.modal-ampliada-card {
  background: #183765;
  border-radius: 18px;
  padding: 30px 30px 25px;
  display: flex;
  flex-direction: column;
  align-items: center;
  min-width: 280px;
  min-height: 240px;
  box-shadow: 0 15px 60px #16213a60;
  animation: modal-pop .25s cubic-bezier(.25, .46, .45, .94);
}

/* /// ============ Imagem Ampliada ============ */
/* Foto quadrada com cantos arredondados e sombra */
.foto-ampliada {
  width: 180px;
  height: 180px;
  border-radius: 16px;
  object-fit: cover;
  background: #254277;
  margin-bottom: 19px;
  box-shadow: 0 7px 24px #10345848;
}

/* /// ============ Textos/Metadados ============ */
/* Bloco textual centralizado com nome e ano */
.info-ampliada {
  text-align: center;
  color: #fff;
  margin-bottom: 14px;
}

/* Nome do estudante (destaque) */
.info-ampliada strong {
  display: block;
  font-size: 1.22rem;
  font-weight: 800;
  color: #3bc7ff;
}

/* Ano/etapa (opcional) */
.ano-texto {
  color: #39f4b6;
  font-size: 1.05rem;
  margin-top: 3px;
  display: block;
}

/* /// ============ Ações ============ */
/* Container dos botões do modal */
.modal-btns {
  display: flex;
  justify-content: center;
  margin-top: 6px;
}

/* Botão "Fechar" — reaproveita padrão de "Cancelar" do projeto */
.btn-cancelar {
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

.btn-cancelar:hover,
.btn-cancelar:focus-visible {
  background: #ff5b5b;
  color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255, 91, 91, .25);
  outline: none;
}

.btn-cancelar:active {
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
}

/* /// ============ Animações ============ */
/* Animação de entrada do card (leve escala + fade) */
@keyframes modal-pop {
  from { transform: scale(.92); opacity: 0; }
  to   { transform: scale(1);   opacity: 1; }
}

/* /// ============ Transições do <transition name="modal"> ============ */
/* Transições de opacidade para a entrada/saída do modal (backdrop/card) */
.modal-enter-active,
.modal-leave-active {
  transition: opacity .18s ease;
}

.modal-enter-from,
.modal-leave-to {
  opacity: 0;
}
</style>
