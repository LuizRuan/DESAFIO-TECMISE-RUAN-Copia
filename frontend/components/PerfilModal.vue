<!--
/// Projeto: Tecmise
/// Arquivo: components/PerfilModal.vue
/// Responsabilidade: Modal de edição de perfil (avatar, nome e e-mail) com validação mínima, controle de edição do nome e upload de foto.
/// Dependências principais: Vue (Composition API), FileReader API, DOM (document.getElementById), CSS Transitions.
/// Pontos de atenção: mutação de props aninhadas (form), acessibilidade (foco/ESC), ID de título fixo (risco de duplicidade), prevenção de autofill baseada em inputs “fake”.

Exemplo mínimo de uso:
  <PerfilModal
    :show="isPerfilAberto"
    :form="perfilForm"           // { nome, email, fotoUrl }
    :erros="errosDoPerfil"       // ex.: { email: '...' }
    :erro="erroGeral"            // string opcional
    @salvar="salvarPerfil"
    @salvar-nome="salvarNomeInline"
    @fechar="isPerfilAberto=false"
    @logout="fazerLogout"
  />
-->

<!-- PerfilModal.vue -->
<template>
  <!-- ============ Overlay + Cartão do Modal ============ -->
  <transition name="modal">
    <div
      v-if="show"
      class="modal-bg"
      role="dialog"
      aria-modal="true"
      :aria-labelledby="tituloId"
      @click.self="onFechar"
    >
      <div class="modal-card" @click.stop>
        <h3 :id="tituloId" class="modal-title">Editar Perfil</h3>

        <p v-if="erro" class="erro-msg">{{ erro }}</p>

        <!-- ============ Formulário ============ -->
        <form @submit.prevent="onSalvar" autocomplete="off" novalidate>
          <!-- inputs fantasmas anti-autofill -->
          <input type="text" name="fakeusernameremembered" autocomplete="off" style="display:none" />
          <input type="password" name="fakepasswordremembered" autocomplete="off" style="display:none" />

          <!-- Avatar -->
          <div class="avatar-edit">
            <label for="foto-perfil">
              <img :src="form.fotoUrl || defaultAvatar" class="avatar-img" alt="Foto de perfil" />
              <input id="foto-perfil" type="file" accept="image/*" @change="onFotoPerfilChange" hidden />
            </label>
            <span class="avatar-upload-text" @click="dispararInputPerfil()">Alterar foto</span>
          </div>

          <!-- Nome (lápis/✓) -->
          <div class="input-wrap">
            <input
              ref="nomeInput"
              v-model="localNome"
              v-no-autocomplete
              :readonly="!editandoNome"
              :data-allow-edit="String(editandoNome)"
              type="text"
              :name="`nome-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="Nome de usuário"
              autocapitalize="words"
              autocorrect="off"
              spellcheck="false"
              :class="{ erroInput: !!errosLocal.nome }"
              @focus="touched.nome = true"
              @input="touched.nome && validarNome()"
              @keydown.enter.prevent="autoSalvarNome"
              @blur="editandoNome && autoSalvarNome()"
              @keydown="!editandoNome && $event.preventDefault()"
            />
            <button
              type="button"
              class="icon-btn"
              :aria-label="editandoNome ? 'Concluir edição do nome' : 'Editar nome'"
              @click="toggleEditarNome"
            >
              <svg v-if="!editandoNome" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
                <path d="M3 17.25V21h3.75L17.81 9.94l-3.75-3.75L3 17.25z"/>
                <path d="M20.71 7.04a1 1 0 0 0 0-1.42L18.37 3.29a1 1 0 0 0-1.42 0l-1.83 1.83 3.75 3.75 1.84-1.83z"/>
              </svg>
              <svg v-else xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">
                <path d="M9 16.2 4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4z"/>
              </svg>
            </button>
          </div>
          <p v-if="errosLocal.nome" class="erro-msg">{{ errosLocal.nome }}</p>

          <!-- E-mail readonly -->
          <input
            v-model="form.email"
            type="email"
            placeholder="Seu e-mail"
            readonly
            tabindex="-1"
            class="email-readonly"
          />
          <p v-if="erros?.email" class="erro-msg">{{ erros.email }}</p>

          <!-- Botões -->
          <div class="modal-btns">
            <button type="submit" class="btn-salvar">Salvar</button>
            <button type="button" class="btn-cancelar" @click="onFechar">Cancelar</button>
          </div>

          <button class="logout-btn" type="button" @click="onLogout">Sair da conta</button>
        </form>
      </div>
    </div>
  </transition>
</template>

<script setup>
/*
/// ============ Configurações & Constantes ============
*/
import { ref, reactive, watch, nextTick, onMounted } from 'vue'

/** ID do título usado para rotular o role="dialog" via aria-labelledby. */
const tituloId = 'perfil-modal-title'

/*
/// ============ Diretivas Locais ============
/// Diretiva local para mitigar autofill e bloquear edição até o modo "editandoNome".
*/

/**
 * Diretiva `v-no-autocomplete`
 * - Marca o input como readonly por padrão e remove ao focar somente se `data-allow-edit="true"`.
 * - Desabilita correção e spellcheck no elemento.
 * @example
 *  <input v-no-autocomplete :data-allow-edit="String(editandoNome)" />
 */
const vNoAutocomplete = {
  mounted (el) {
    el.setAttribute('readonly', '')
    el.setAttribute('autocorrect', 'off')
    el.setAttribute('spellcheck', 'false')
    const onFocus = () => {
      const allow = el.getAttribute('data-allow-edit') === 'true'
      if (!allow) { el.blur(); return }
      el.removeAttribute('readonly')
    }
    el.addEventListener('focus', onFocus)
  }
}

/*
/// ============ UID por instância (anti-autofill) ============
*/
/** UID aleatório para isolar seção de autocomplete e evitar “colar” dados entre instâncias. */
const uid = ref('')
onMounted(() => { uid.value = Math.random().toString(36).slice(2) })

/*
/// ============ Props & Emits ============
*/
/**
 * Props:
 * - show: controla visibilidade do modal.
 * - form: objeto mutável com { nome, email, fotoUrl } (o pai fornece e escuta eventos).
 * - erros: mapa de erros por campo (ex.: { email: '...' }).
 * - erro: mensagem de erro geral.
 * - defaultAvatar: URL fallback para avatar.
 *
 * Eventos:
 * - salvar: solicitado ao submeter formulário completo.
 * - salvar-nome: salvar apenas o nome (edição inline) sem fechar modal.
 * - fechar: fechar modal.
 * - logout: acionar fluxo de saída da conta.
 */
const props = defineProps({
  show: Boolean,
  form: { type: Object, default: () => ({}) },
  erros: { type: Object, default: () => ({}) },
  erro: String,
  defaultAvatar: {
    type: String,
    default: 'https://ui-avatars.com/api/?background=2db6ff&color=fff&name=U'
  }
})
const emit = defineEmits(['salvar', 'salvar-nome', 'fechar', 'logout'])

/*
/// ============ Estado Local (Nome) ============
*/
/** Ref do input para direcionar foco quando entrar em modo de edição. */
const nomeInput = ref(null)
/** Buffer local de nome para edição inline sem confirmar imediatamente. */
const localNome = ref(props.form?.nome || '')
/** Flag indicando se o nome está em modo de edição (habilita digitação). */
const editandoNome = ref(false)
/** Campos “tocados” (para validação reativa leve). */
const touched = reactive({ nome: false })
/** Erros locais (não provenientes do pai). */
const errosLocal = reactive({ nome: '' })

/**
 * Sincroniza `localNome` quando o nome no form pai muda
 * (exceto enquanto o usuário está editando localmente).
 */
watch(() => props.form?.nome, v => {
  if (!editandoNome.value) localNome.value = v || ''
})

/**
 * Valida nome localmente.
 * Regras:
 * - Mínimo de 2 caracteres (exemplo simples; ajuste conforme regra de negócio).
 */
function validarNome () {
  const v = (localNome.value || '').trim()
  errosLocal.nome = v.length < 2 ? 'Informe seu nome completo.' : ''
}

/**
 * Alterna modo de edição do nome:
 * - Ao entrar em edição: foca o input.
 * - Ao sair: tenta auto-salvar (se válido).
 */
function toggleEditarNome () {
  if (!editandoNome.value) {
    editandoNome.value = true
    nextTick(() => nomeInput.value?.focus())
  } else {
    autoSalvarNome()
  }
}

/**
 * Auto-salva o nome:
 * - Valida, compara com valor atual e emite `salvar-nome` se houve alteração.
 * - Não fecha o modal.
 */
function autoSalvarNome () {
  validarNome()
  if (errosLocal.nome) return
  const novo = (localNome.value || '').trim()
  const atual = (props.form?.nome || '').trim()
  if (novo && novo !== atual) {
    // Nota: mutação de prop aninhada; ver Observações Técnicas.
    props.form.nome = novo
    emit('salvar-nome') // NÃO fecha o modal
  }
  editandoNome.value = false
}

/*
/// ============ Avatar (Upload) ============
*/
/**
 * Lê arquivo de imagem e converte para DataURL, atribuindo em `form.fotoUrl`.
 * - Rejeita arquivos > 5MB (alert).
 * - Não realiza validação MIME aprofundada ou otimização de imagem.
 */
function onFotoPerfilChange (e) {
  const file = e.target.files?.[0]
  if (!file) return
  if (file.size > 5 * 1024 * 1024) { alert('A imagem deve ter até 5MB!'); return }
  const reader = new FileReader()
  reader.onload = evt => { props.form.fotoUrl = evt.target.result }
  reader.readAsDataURL(file)
}

/**
 * Dispara clique no input file de avatar.
 * Uso: ao clicar no texto “Alterar foto”.
 */
function dispararInputPerfil () {
  document.getElementById('foto-perfil')?.click()
}

/*
/// ============ Ações do Form ============
*/
/**
 * Submit do formulário:
 * - Valida nome, sincroniza `form.nome` e emite `salvar` (pai decide fechar modal).
 */
function onSalvar () {
  validarNome()
  if (errosLocal.nome) return
  props.form.nome = (localNome.value || '').trim()
  emit('salvar')        // aqui o pai pode persistir e FECHAR
}
/** Fecha o modal (apenas emite evento). */
function onFechar () { emit('fechar') }
/** Solicita logout (apenas emite evento). */
function onLogout () { emit('logout') }
</script>

<style scoped>
/* =========================================================
   Tipografia base para o modal
========================================================= */
.modal-card, .modal-card * { font-family: var(--app-font, 'Montserrat'), Arial, sans-serif }

/* =========================================================
   Overlay / Card
========================================================= */
.modal-bg{ position:fixed; inset:0; background:rgba(23,40,64,.74); display:flex; align-items:center; justify-content:center; z-index:99 }
.modal-card{ background:#183765; border-radius:15px; width:90%; max-width:430px; box-shadow:0 12px 50px #16213a42; text-align:center; padding:2.1rem 1.5rem 1.7rem; animation:modal-pop .3s ease }
@keyframes modal-pop{ from{ transform:scale(.9); opacity:0 } to{ transform:scale(1); opacity:1 } }
.modal-title{ color:#3bc7ff; font-weight:700; font-size:1.16rem; margin-bottom:17px }

/* =========================================================
   Avatar
========================================================= */
.avatar-edit{ display:flex; flex-direction:column; align-items:center; margin-bottom:18px }
.avatar-img{ width:70px; height:70px; border-radius:50%; object-fit:cover; margin-bottom:5px; border:3px solid #36c5ff44; background:#193255; cursor:pointer }
.avatar-upload-text{ color:#3bc7ff; font-size:.96rem; cursor:pointer; transition:color .16s }
.avatar-upload-text:hover{ color:#fff }

/* =========================================================
   Campo Nome (input + ícone editar/salvar)
========================================================= */
.input-wrap{ position:relative; height:46px; margin-bottom:10px }
.input-wrap input{
  width:100%; height:100%; padding:0 44px 0 14px; border-radius:8px; border:1.2px solid #3b5998;
  background:#25447b; color:#fff; font-size:.97rem; outline:none; transition:border .18s, background .18s, box-shadow .18s;
}
.input-wrap input::placeholder{ color:#a2cfff }
.input-wrap input:focus{ border-color:#3bc7ff; background:#295291; box-shadow:0 0 0 3px rgba(60,193,255,.18) }
.input-wrap input[readonly]{ opacity:.95; cursor:default }
.icon-btn{ position:absolute; top:50%; right:10px; transform:translateY(-50%); width:34px; height:34px; display:flex; align-items:center; justify-content:center; border:none; background:transparent; cursor:pointer; border-radius:50%; transition:background .15s }
.icon-btn:hover{ background:rgba(60,193,255,.15) }
.icon-btn svg{ width:20px; height:20px; fill:#36c0ff }

/* =========================================================
   E-mail readonly (fora da navegação por tab)
========================================================= */
.email-readonly{
  width:100%; padding:.57rem 1rem; margin-bottom:14px; border-radius:8px; border:1.2px solid #3b5998;
  background:#25447b; color:#91cfff; font-size:.97rem; cursor:not-allowed; opacity:.95; outline:none;
}
.email-readonly::placeholder{ color:#a2cfff }
.email-readonly:focus{ border-color:#3bc7ff; background:#295291; box-shadow:0 0 0 3px rgba(60,193,255,.18) }

/* =========================================================
   Erros
========================================================= */
.erroInput{ border-color:#ff5b5b !important; background:#331c1c !important }
.erro-msg{ color:#ff5b5b; font-size:.91rem; margin:-6px 0 10px; text-align:left }

/* =========================================================
   Botões padrão do formulário
========================================================= */
.modal-btns{ display:flex; gap:12px; justify-content:center; margin-top:6px }
.btn-salvar{
  padding:.62rem 1.09rem; border-radius:7px; border:none; font-size:1.01rem; font-weight:600; cursor:pointer;
  background:linear-gradient(90deg,#32e0ff 30%,#2956a6 100%); color:#fff;
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s;
  background-size:200% 100%; background-position:0 0; box-shadow:0 6px 16px rgba(50,224,255,.15);
}
.btn-salvar:hover{ transform:translateY(-1px) scale(1.02); filter:brightness(1.06); background-position:100% 0; box-shadow:0 10px 24px rgba(50,224,255,.28) }
.btn-cancelar{
  padding:.62rem 1.09rem; border-radius:7px; border:none; font-size:1.01rem; font-weight:600; cursor:pointer;
  background:#2b334b; color:#f64f61; transition: transform .16s, background .18s, color .18s, box-shadow .16s;
  box-shadow:0 6px 16px rgba(15,25,45,.25);
}
.btn-cancelar:hover{ background:#ff5b5b; color:#fff; transform:translateY(-1px); box-shadow:0 10px 22px rgba(255,91,91,.25) }

/* =========================================================
   Foco coerente e Ação de Logout
========================================================= */
.input-wrap input:focus,
.modal-card input:focus{ border-color:#3bc7ff; background:#295291; box-shadow:0 0 0 3px rgba(60,193,255,.18) }

.logout-btn{
  display: block;
  width: 100%;
  margin-top: 22px;

  border: none;
  border-radius: 7px;
  padding: 0.62rem 1.09rem;

  background: #2b334b;
  color: #f64f61;

  font-size: 1rem;
  font-weight: 600;
  text-align: center;
  cursor: pointer;

  transition: background .17s, color .16s, transform .16s, box-shadow .16s;
  box-shadow: 0 6px 16px rgba(15,25,45,.25);
}

.logout-btn:hover,
.logout-btn:focus-visible{
  background: #ff5b5b;
  color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255,91,91,.25);
  outline: none;
}

.logout-btn:active{
  transform: translateY(0) scale(.98);
}
</style>
