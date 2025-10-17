<!--
/// Projeto: Tecmise
/// Arquivo: components/TutorialOverlay.vue
/// Responsabilidade: Componente de overlay para tutorial guiado (product tour) com foco, posicionamento dinâmico da “bolha” e travamento de foco.
/// Dependências principais: vue (Composition API), DOM APIs (querySelector, getBoundingClientRect, scrollIntoView), Fetch API.
/// Pontos de atenção: SSR/DOM-only (acessa `document/window`), acessibilidade (ARIA/nested dialogs/teclas), persistência de status (chamada `fetch`), estilos com `overflow` no body.

Exemplo mínimo de uso:
  <TutorialOverlay
    :show="showTutorial"
    :user-id="currentUserId"
    api-base="https://api.seudominio.com"
    @close="showTutorial=false"
    @demo-lock="(locked)=>{ /* desabilitar interações do app quando true */ }"
  />
-->

<template>
  <!-- ============ Overlay raiz (Backdrop + Container de diálogo) ============ -->
  <transition name="fade">
    <div
      v-if="show"
      class="tut-overlay"
      role="dialog"
      aria-modal="true"
      @click.stop
      @keydown.esc.prevent="finalizar(true)"
    >
      <!-- ============ Bolha (conteúdo do passo) ============ -->
      <!--
        Animação entre passos. A classe depende da direção registrada em `direction`.
        forward  -> 'step-next'
        backward -> 'step-prev'
      -->
      <transition :name="direction === 'forward' ? 'step-next' : 'step-prev'" mode="out-in">
        <div
          :key="passoAtual.key"
          class="tut-bubble"
          :style="bubbleStyle"
          ref="bubbleRef"
          role="dialog"
          aria-modal="true"
          :aria-labelledby="`tut-title-${passoAtual.key}`"
          @click.stop
          @keydown.tab.prevent="onTabKey"
        >
          <!-- Ação de pular tutorial -->
          <button class="btn-skip" type="button" @click="finalizar(true)" aria-label="Pular tutorial">
            Pular
          </button>

          <!-- Título e descrição do passo atual -->
          <h3 class="tut-title" :id="`tut-title-${passoAtual.key}`">{{ passoAtual.title }}</h3>
          <p class="tut-text">{{ passoAtual.text }}</p>

          <!-- Indicadores de progresso (dots) -->
          <div class="dots" role="tablist" aria-label="Progresso do tutorial">
            <span
              v-for="(s,i) in steps"
              :key="s.key"
              class="dot"
              :class="{ active: i === step }"
              :aria-current="i === step ? 'step' : undefined"
            />
          </div>

          <!-- Ações de navegação do tutorial -->
          <div class="tut-actions">
            <button
              class="btn ghost"
              type="button"
              :disabled="step === 0"
              v-show="step > 0"
              @click="voltar"
              ref="btnVoltar"
            >
              Voltar
            </button>

            <button
              class="btn primary"
              type="button"
              @click="avancar"
              ref="btnProximo"
            >
              {{ step === steps.length - 1 ? 'Concluir' : 'Próximo' }}
            </button>
          </div>
        </div>
      </transition>

      <!-- ============ Anel de foco (realce do alvo) ============ -->
      <div
        v-if="passoAtual.mode === 'target' && targetRect"
        class="tut-ring"
        :style="focusStyle"
        aria-hidden="true"
      />
    </div>
  </transition>
</template>

<script setup>
/*
/// ============ Configurações & Constantes ============
/// (Somente comentários e documentação; nenhuma alteração funcional.)
*/

import { computed, nextTick, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'

/**
 * Propriedades de configuração do tutorial.
 * - show: controla a visibilidade do overlay.
 * - userId: usado para persistir tutorial visto via API.
 * - apiBase: base para o endpoint de persistência.
 * - seletores: CSS selectors dos elementos alvo (para destacar ao longo do tour).
 *
 * Nota: valores padrão permitem funcionamento local; para produção, parametrizar.
 */
const props = defineProps({
  show: { type: Boolean, default: false },
  userId: { type: Number, default: 0 },
  apiBase: { type: String, default: 'http://localhost:8080' },
  seletorAnoTurmaBtn:  { type: String, default: '[data-tutorial="btn-ano"]' },
  seletorBuscarBtn:    { type: String, default: '[data-tutorial="btn-busca"]' },
  seletorNovoAlunoBtn: { type: String, default: '[data-tutorial="btn-aluno"]' },
  seletorPerfilBtn:    { type: String, default: '[data-tutorial="btn-perfil"]' }
})

/**
 * Eventos emitidos:
 * - close: solicitado ao encerrar/ocultar o tutorial.
 * - demo-lock: booleano para bloquear interações do app durante o tutorial.
 * - abrir/fechar modais (ano, estudante, perfil): garantem UI consistente entre passos.
 */
const emit = defineEmits([
  'close','demo-lock',
  'abrir-modal-ano','fechar-modal-ano',
  'abrir-modal-estudante','fechar-modal-estudante',
  'abrir-modal-perfil','fechar-modal-perfil'
])

/*
/// ============ Helpers utilitários ============
/// Funções puras e helpers simples.
*/

/**
 * Safe querySelector com try/catch para evitar exceções por seletores inválidos.
 * @param {string} sel CSS selector
 * @returns {Element|null}
 */
const qs = (sel)=>{ try{return document.querySelector(sel)}catch{return null} }

/**
 * Restrição de valor em intervalo [min,max].
 * @param {number} v
 * @param {number} min
 * @param {number} max
 * @returns {number}
 */
const clamp = (v,min,max)=>Math.min(max,Math.max(min,v))

/*
/// ============ Modelo de dados do tutorial ============
/// Passos e estado de navegação.
*/

/**
 * Lista reativa de passos do tutorial.
 * Cada passo pode ser 'center' (bolha centralizada) ou 'target' (ancora em elemento alvo).
 * selector: função que resolve para o elemento de destino com base nos props.
 */
const steps = reactive([
  { key:'home',   title:'Bem-vinda(o) à plataforma Tecmise.', text:'Feita para administrar dados de seus estudantes.', mode:'center' },
  { key:'ano',    title:'Ano e Turma.', text:'Neste campo você poderá criar um novo ano e turma.', mode:'target', selector:()=>qs(props.seletorAnoTurmaBtn) },
  { key:'buscar', title:'Buscar Estudante.', text:'Para pesquisar o estudante é preciso do nome ou e-mail.', mode:'target', selector:()=>qs(props.seletorBuscarBtn) },
  { key:'aluno',  title:'Novo Estudante.', text:'Antes de cadastrar um novo estudante, crie um ano e turma.', mode:'target', selector:()=>qs(props.seletorNovoAlunoBtn) },
  { key:'perfil', title:'Perfil.', text:'Gerencie seu perfil.', mode:'target', selector:()=>qs(props.seletorPerfilBtn) }
])

/** Índice do passo atual (0..steps.length-1). */
const step       = ref(0)
/** Objeto do passo atual derivado do índice. */
const passoAtual = computed(()=>steps[step.value])
/** Dimensões e posição do alvo atual (quando mode === 'target'). */
const targetRect = ref(null)
/** Direção de navegação: 'forward' ou 'backward' (usada pelas transições). */
const direction  = ref('forward')

/*
/// ============ Refs de elementos e foco ============
/// Gerenciamento de foco, trap e referências a botões/bolha.
*/

const bubbleRef  = ref(null)
const btnProximo = ref(null)
const btnVoltar  = ref(null)
let focusables = []
let rafId = null
let lastActive = null

/*
/// ============ Funções Internas (helpers) ============
*/

/**
 * Recalcula a posição/âncora da bolha com base no passo atual.
 * - Limpa halos anteriores.
 * - Centraliza quando o passo é 'center'.
 * - Quando há alvo, faz scroll para o alvo e desenha halo + ring (via computed `focusStyle`).
 * Efeitos colaterais:
 * - Manipula classes no DOM (.tut-halo).
 * - Atualiza `targetRect`.
 */
function atualizarPosicao(){
  document.querySelectorAll('.tut-halo').forEach(el=>el.classList.remove('tut-halo'))

  if(passoAtual.value.mode==='center'){ targetRect.value=null; return }

  const el = passoAtual.value.selector?.()
  if(!el){ targetRect.value=null; return }

  try{ el.scrollIntoView({behavior:'instant', block:'center', inline:'center'}) }catch{}
  el.classList.add('tut-halo')
  targetRect.value = el.getBoundingClientRect()
}

/**
 * Estilo computado da bolha (posicionamento absoluto).
 * Tenta colocar à direita > à esquerda > abaixo > acima do alvo, com margens mínimas.
 * Fallback: centraliza no viewport.
 */
const bubbleStyle = computed(()=>{
  if(!targetRect.value) return { left:'50%', top:'50%', transform:'translate(-50%, -50%)' }
  const r=targetRect.value, vw=innerWidth, vh=innerHeight, m=16, gap=12
  const bw=bubbleRef.value?.offsetWidth??520, bh=bubbleRef.value?.offsetHeight??180
  if(vw-r.right-m>=bw) return { top:`${clamp(r.top+r.height/2-bh/2,m,vh-bh-m)}px`, left:`${r.right+gap}px` }
  if(r.left-m>=bw)    return { top:`${clamp(r.top+r.height/2-bh/2,m,vh-bh-m)}px`, left:`${r.left-bw-gap}px` }
  if(vh-r.bottom-m>=bh) return { top:`${r.bottom+gap}px`, left:`${clamp(r.left+r.width/2-bw/2,m,vw-bw-m)}px` }
  return { top:`${Math.max(m,r.top-bh-gap)}px`, left:`${clamp(r.left+r.width/2-bw/2,m,vw-bw-m)}px` }
})

/**
 * Estilo computado do anel de foco sobre o alvo.
 */
const focusStyle = computed(()=>{
  if(!targetRect.value) return {}
  const pad=6, r=targetRect.value
  return { top:`${r.top-pad}px`, left:`${r.left-pad}px`, width:`${r.width+pad*2}px`, height:`${r.height+pad*2}px` }
})

/**
 * Aplica os efeitos necessários ao entrar em um passo:
 * - Fecha modais potencialmente abertos.
 * - Emite `demo-lock` para congelar UI.
 * - Aguarda layout, recalcula posição e coleta focáveis.
 * - Foca o botão "Próximo".
 *
 * @returns {Promise<void>}
 */
async function aplicarEfeitosDoPasso(){
  emit('fechar-modal-ano'); emit('fechar-modal-estudante'); emit('fechar-modal-perfil')
  emit('demo-lock', true)
  await nextTick()
  atualizarPosicao()
  await nextTick()
  coletarFocaveis()
  btnProximo.value?.focus()
}

/**
 * Volta um passo, se possível.
 * Side-effects: atualiza `step` (desencadeia watchers e recalcula UI).
 */
function voltar(){ if(step.value>0) step.value-- }

/**
 * Avança um passo; se estiver no último, finaliza o tutorial.
 * @returns {Promise<void>|void}
 */
async function avancar(){
  if(step.value < steps.length-1){ step.value++; return }
  await finalizar(false)
}

/**
 * Finaliza o tutorial.
 * - Opcionalmente persiste "tutorial_visto" para o usuário (quando não pulado).
 * - Restaura scroll do body e foco anterior.
 * - Emite eventos de desbloqueio e fechamento.
 *
 * @param {boolean} pulado Indica se o encerramento foi por "pular".
 * @returns {Promise<void>}
 *
 * Observação: a resposta do fetch é ignorada (fire-and-forget).
 */
async function finalizar(pulado=false){
  try{
    if(!pulado && props.userId){
      await fetch(`${props.apiBase}/api/usuario/${props.userId}/tutorial`,{
        method:'PUT', headers:{'Content-Type':'application/json'},
        body:JSON.stringify({ tutorial_visto:true })
      })
    }
  }catch{}
  emit('fechar-modal-ano'); emit('fechar-modal-estudante'); emit('fechar-modal-perfil')
  emit('demo-lock', false)
  document.querySelectorAll('.tut-halo').forEach(el=>el.classList.remove('tut-halo'))
  document.body.style.overflow=''
  if(lastActive && typeof lastActive.focus==='function') lastActive.focus()
  emit('close')
}

/*
/// ============ Focus trap (acessibilidade) ============
*/

/**
 * Coleta elementos focáveis dentro da bolha para criar o "focus trap".
 * Fallback: a própria bolha se não houver itens focáveis internos.
 */
function coletarFocaveis(){
  const sel=['button:not([disabled])','[href]','input:not([disabled])','select:not([disabled])','textarea:not([disabled])','[tabindex]:not([tabindex="-1"])'].join(',')
  focusables = Array.from(bubbleRef.value?.querySelectorAll(sel) || [])
  if(!focusables.length && bubbleRef.value) focusables=[bubbleRef.value]
}

/**
 * Handler para tecla TAB, ciclando foco entre o primeiro e o último elemento focável.
 * @param {KeyboardEvent} e
 */
function onTabKey(e){
  if(!focusables.length) coletarFocaveis()
  const first=focusables[0], last=focusables[focusables.length-1], active=document.activeElement
  if(e.shiftKey){
    if(active===first || !bubbleRef.value?.contains(active)){ e.preventDefault?.(); last?.focus() }
    return
  }
  if(active===last || !bubbleRef.value?.contains(active)){ e.preventDefault?.(); first?.focus() }
}

/*
/// ============ Listeners & Watchers ============
*/

/**
 * Solicita um novo ciclo de cálculo de posição usando requestAnimationFrame
 * (throttling natural contra eventos de scroll/resize).
 */
function onRafRecalc(){ cancelAnimationFrame(rafId); rafId=requestAnimationFrame(()=>atualizarPosicao()) }

/**
 * Observa `props.show` para iniciar/encerrar o tutorial.
 * - Ao abrir: bloqueia scroll do body, reseta step, aplica efeitos, e registra listeners de scroll/resize.
 * - Ao fechar: remove listeners, remove halos e restaura overflow do body.
 */
watch(()=>props.show, async v=>{
  if(v){
    lastActive=document.activeElement
    document.body.style.overflow='hidden'
    step.value=0
    await nextTick()
    aplicarEfeitosDoPasso()
    addEventListener('resize', onRafRecalc, { passive:true })
    addEventListener('scroll', onRafRecalc, { passive:true })
  }else{
    removeEventListener('resize', onRafRecalc)
    removeEventListener('scroll', onRafRecalc)
    document.querySelectorAll('.tut-halo').forEach(el=>el.classList.remove('tut-halo'))
    document.body.style.overflow=''
  }
})

/**
 * Observa mudanças de passo:
 * - Atualiza a direção de navegação (para a animação).
 * - Reaplica efeitos do passo após o próximo tick.
 */
watch(step, async (nv,ov)=>{
  direction.value = nv>ov ? 'forward' : 'backward'
  await nextTick()
  aplicarEfeitosDoPasso()
})

/*
/// ============ Inicialização/Bootstrap ============
*/

onMounted(()=>{ if(props.show) aplicarEfeitosDoPasso() })
onBeforeUnmount(()=>{
  emit('demo-lock', false)
  document.body.style.overflow=''
  removeEventListener('resize', onRafRecalc)
  removeEventListener('scroll', onRafRecalc)
})
</script>

<style scoped>
/* =========================================================
   Overlay
   - Backdrop semitransparente e container pai do conteúdo do tutorial.
========================================================= */
.fade-enter-active, .fade-leave-active { transition: opacity .18s ease }
.fade-enter-from, .fade-leave-to { opacity: 0 }
.tut-overlay {
  position: fixed;
  inset: 0;
  background: rgba(10,18,34,.72);
  z-index: 9999;
}

/* =========================================================
   Bolha
   - Cartão fixo com gradiente, borda e sombra.
   - Entrada com animação leve (scale + opacity).
========================================================= */
.tut-bubble {
  position: fixed;
  width: 520px; max-width: calc(100vw - 40px);
  padding: 22px 22px 18px;
  background: linear-gradient(180deg,#193a6e 0%, #162f59 100%);
  border: 1px solid #2ca8ff55; border-radius: 16px;
  box-shadow: 0 30px 120px #0a2c7040, inset 0 0 0 1px #1c4c8a80;
  color: #e8f6ff;
  outline: none;
  /* animação de entrada */
  animation: bubbleIn .22s var(--tut-ease-out);
  will-change: transform, opacity;
}
@keyframes bubbleIn {
  from { opacity: 0; transform: scale(.98) translateZ(0) }
  to   { opacity: 1; transform: scale(1)   translateZ(0) }
}

.btn-skip {
  position: absolute; top: 10px; right: 12px;
  background: transparent; border: 0;
  color: #7ed3ff; font-weight: 700; cursor: pointer;
}
.tut-title { color: #43c9ff; font-weight: 700; font-size: 1.18rem; margin: 6px 0 8px }
.tut-text { color: #e8f6ff; line-height: 1.35rem; margin-bottom: 12px }

/* =========================================================
   Dots
   - Indicadores do progresso do tutorial.
========================================================= */
.dots { display: flex; gap: 8px; margin: 4px 0 14px }
.dot {
  width: 8px; height: 8px; border-radius: 50%;
  background: #2f6fa6; opacity: .7;
}
.dot.active { background: #35c0ff; opacity: 1; box-shadow: 0 0 0 3px #35c0ff22 }

/* =========================================================
   Botões (padrão + animações)
========================================================= */
.tut-actions { display: flex; justify-content: flex-end; gap: 10px }
.btn {
  -webkit-appearance: none; appearance: none;
  padding: .62rem 1.09rem; border-radius: 7px; border: none;
  font-size: 1.01rem; font-weight: 700; cursor: pointer;
  position: relative; overflow: hidden;
  transform: translateZ(0);
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s;
}
.btn:focus { outline: none }

/* ➜ Azul padrão */
.btn.primary {
  background: linear-gradient(90deg, #32e0ff 30%, #2956a6 100%);
  color: #fff;
  background-size: 200% 100%; background-position: 0 0;
  box-shadow: 0 6px 16px rgba(50,224,255,.15);
}
.btn.primary:hover {
  transform: translateY(-1px) scale(1.02);
  filter: brightness(1.06);
  background-position: 100% 0;
  box-shadow: 0 10px 24px rgba(50,224,255,.28);
}

/* ➜ Ghost (Cancelar) */
.btn.ghost {
  background: #2b334b; color: #f64f61;
  box-shadow: 0 6px 16px rgba(15,25,45,.25);
}
.btn.ghost:hover {
  background: #ff5b5b; color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255,91,91,.25);
}

/* ➜ Press + Bounce */
.btn:active { animation: press .18s var(--tut-ease-in) }
@keyframes press {
  0%   { transform: translateY(0)   scale(1) }
  50%  { transform: translateY(0)   scale(.97) }
  100% { transform: translateY(0)   scale(1) }
}

/* ➜ Ripple discreto */
.btn.primary::after {
  content:""; position:absolute;
  top:50%; left:50%; width:0; height:0;
  border-radius:50%; background: rgba(255,255,255,.25);
  transform: translate(-50%,-50%);
  pointer-events:none;
}
.btn.primary:active::after {
  width: 220%; height: 220%;
  transition: width .35s ease, height .35s ease, opacity .4s ease;
  opacity: 0;
}

/* =========================================================
   Ring & Halo
   - Destaque visual do alvo do passo.
========================================================= */
.tut-ring {
  position: fixed; pointer-events: none;
  border: 3px solid #7fd8ff; border-radius: 14px;
  box-shadow: 0 0 0 0 rgba(127,216,255,.35);
  animation: ringSoft 1.8s ease-in-out infinite;
  z-index: 3;
}
@keyframes ringSoft {
  0%,100% { box-shadow: 0 0 0 0   rgba(127,216,255,.35) }
  50%     { box-shadow: 0 0 0 10px rgba(127,216,255,.10) }
}

:deep(.tut-halo) {
  position: relative; z-index: 2;
  outline: 3px solid rgba(127,216,255,.95);
  border-radius: 12px !important;
  animation: haloPulse 1.6s ease-in-out infinite;
  transition: outline-color .3s var(--tut-ease-out);
}
@keyframes haloPulse {
  0%,100% { outline-color: rgba(127,216,255,.95) }
  50%     { outline-color: rgba(127,216,255,.55) }
}

/* =========================================================
   Transições de passo (com blur + slide)
========================================================= */
:root {
  --tut-dur: .26s;
  --tut-ease-in: cubic-bezier(.22,.61,.36,1);
  --tut-ease-out: cubic-bezier(.16,.84,.44,1);
}

.step-next-enter-active,
.step-prev-enter-active,
.step-next-leave-active,
.step-prev-leave-active {
  transition:
    opacity var(--tut-dur) var(--tut-ease-out),
    transform var(--tut-dur) var(--tut-ease-out),
    filter var(--tut-dur) var(--tut-ease-out);
  will-change: transform, opacity, filter;
}

.step-next-enter-from { opacity: 0; transform: translateY(10px) scale(.98); filter: blur(2px) }
.step-next-leave-to   { opacity: 0; transform: translateX(-12px) scale(.98); filter: blur(2px) }

.step-prev-enter-from { opacity: 0; transform: translateY(10px) scale(.98); filter: blur(2px) }
.step-prev-leave-to   { opacity: 0; transform: translateX(12px)  scale(.98); filter: blur(2px) }
</style>
