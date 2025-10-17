<!--
/// Projeto: Tecmise
/// Arquivo: components/EstudanteModal.vue
/// Responsabilidade: Modal de criação/edição de estudante com validações de campos, máscaras (CPF/Data/Telefone), verificação de duplicidade (CPF/E-mail), bloqueio agressivo de autocomplete e upload/preview de avatar.
/// Dependências principais: Vue 3 (Composition API), componente filho CustomSelect.vue.
/// Pontos de atenção: IDs randômicos (SSR/hidratação), validação de e-mail com domínios whitelisted, coerção de datas futuras para "hoje", foco/ESC globais. Veja "⚠ Observações Técnicas".

/// ============ Configurações & Constantes ============
/// - Diretiva local `v-no-autocomplete` para atrasar autocomplete (readonly até 1º foco).
/// - Domínios de e-mail permitidos; funções utilitárias de data/CPF/telefone.
/// - UID por montagem para names/autocomplete "section-<uid>" nos inputs.
///
/// ============ Tipos & Interfaces ============
/// - Props: { show, editando, form, erros, anosTurmas[], defaultAvatar, checkCpf?, checkEmail? }.
/// - Emits: 'salvar', 'fechar', 'update:form', 'update:show'.
///
/// ============ Variáveis de Módulo ============
/// - Estado local `local`, flags `touched` e mensagens `msg`; refs `salvando`, `modalRef`, `uid`.
///
/// ============ Funções Públicas ============
/// - onSubmit(): valida, checa duplicidades e emite 'update:form' + 'salvar'.
/// - onFechar(): emite 'fechar' e 'update:show=false'.
///
/// ============ Funções Internas (helpers) ============
/// - Máscaras e validações (CPF, e-mail, data, telefone); debounce para checagens remotas.
/// - Sincronização de props para estado local (syncFromProps).
///
/// ============ Inicialização/Bootstrap ============
/// - Listeners de teclado (ESC), foco inicial no modal, sync inicial quando show=true.
///
/// A11Y
/// - role="dialog", aria-modal="true", aria-labelledby, tabindex="0" no card.
/// - Mensagens de erro por campo via aria-invalid/aria-describedby + aria-live.
/// - Botões com foco visível; clique no backdrop fecha o modal.
///
/// Anti-Autofill (3 camadas)
/// 1) Inputs fantasmas no topo do <form>.
/// 2) `name`/`autocomplete` dinâmicos (section-<uid>).
/// 3) Diretiva `v-no-autocomplete` (readonly → remove no 1º foco).
-->

<template>
  <transition name="modal">
    <div v-if="show" class="modal-bg" @click.self="onFechar">
      <div
        ref="modalRef"
        class="modal-card"
        role="dialog"
        aria-modal="true"
        :aria-labelledby="titleId"
        tabindex="0"
        @click.stop
      >
        <h3 :id="titleId" class="modal-title">
          {{ editando ? 'Editar estudante' : 'Novo estudante' }}
        </h3>

        <!-- Avatar -->
        <div class="avatar-edit">
          <label for="foto-estudante">
            <img :src="previewFoto" class="avatar-img" alt="Foto do estudante" />
            <input id="foto-estudante" type="file" accept="image/*" @change="onFotoChange" hidden />
          </label>
          <button type="button" class="avatar-upload-text" @click="abrirSeletorFoto">
            Adicionar / Alterar foto
          </button>
        </div>

        <!-- Formulário -->
        <form class="form-grid" @submit.prevent="onSubmit" autocomplete="off" novalidate>
          <!-- 🔒 inputs fantasmas anti-autocomplete -->
          <input type="text" name="fakeusernameremembered" style="display:none" autocomplete="off" />
          <input type="password" name="fakepasswordremembered" style="display:none" autocomplete="off" />

          <!-- Nome -->
          <div class="field">
            <input
              v-model="local.nome"
              v-no-autocomplete
              type="text"
              :name="`nome-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="Nome completo"
              aria-label="Nome completo"
              autocapitalize="words"
              spellcheck="false"
              :maxlength="120"
              :class="{ erroInput: touched.nome && msg.nome }"
              :aria-invalid="(touched.nome && !!msg.nome) ? 'true' : 'false'"
              :aria-describedby="(touched.nome && msg.nome) ? 'erro-nome' : undefined"
              @input="live('nome')"
              @blur="validarCampo('nome')"
            />
            <p v-if="touched.nome && msg.nome" id="erro-nome" class="erro-msg" aria-live="polite">
              {{ msg.nome }}
            </p>
          </div>

          <!-- CPF -->
          <div class="field">
            <input
              v-no-autocomplete
              :value="cpfMask(local.cpf)"
              :name="`cpf-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="CPF"
              aria-label="CPF"
              inputmode="numeric"
              :class="{ erroInput: touched.cpf && msg.cpf }"
              :aria-invalid="(touched.cpf && !!msg.cpf) ? 'true' : 'false'"
              :aria-describedby="(touched.cpf && msg.cpf) ? 'erro-cpf' : undefined"
              @input="onCpfInput"
              @blur="onCpfBlur"
            />
            <p v-if="touched.cpf && msg.cpf" id="erro-cpf" class="erro-msg" aria-live="polite">
              {{ msg.cpf }}
            </p>
          </div>

          <!-- E-mail -->
          <div class="field">
            <input
              v-model="local.email"
              v-no-autocomplete
              type="text"
              :name="`email-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="E-mail"
              aria-label="E-mail"
              inputmode="email"
              autocapitalize="off"
              spellcheck="false"
              :class="{ erroInput: touched.email && msg.email }"
              :aria-invalid="(touched.email && !!msg.email) ? 'true' : 'false'"
              :aria-describedby="(touched.email && msg.email) ? 'erro-email' : undefined"
              @input="onEmailInput"
              @blur="onEmailBlur"
            />
            <p v-if="touched.email && msg.email" id="erro-email" class="erro-msg" aria-live="polite">
              {{ msg.email }}
            </p>
          </div>

          <!-- Data de nascimento -->
          <div class="field">
            <input
              v-model="local.dataNascimento"
              v-no-autocomplete
              type="text"
              :name="`bday-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="dd/mm/aaaa"
              aria-label="Data de nascimento"
              inputmode="numeric"
              autocorrect="off"
              spellcheck="false"
              :class="{ erroInput: touched.dataNascimento && msg.dataNascimento }"
              :aria-invalid="(touched.dataNascimento && !!msg.dataNascimento) ? 'true' : 'false'"
              :aria-describedby="(touched.dataNascimento && msg.dataNascimento) ? 'erro-data' : undefined"
              @input="onDataInput"
              @blur="onDataBlur"
            />
            <p v-if="touched.dataNascimento && msg.dataNascimento" id="erro-data" class="erro-msg" aria-live="polite">
              {{ msg.dataNascimento }}
            </p>
          </div>

          <!-- Telefone -->
          <div class="field">
            <input
              v-no-autocomplete
              :value="telMask(local.telefone)"
              type="text"
              :name="`tel-${uid}`"
              :autocomplete="`section-${uid} off`"
              placeholder="Telefone"
              aria-label="Telefone"
              inputmode="numeric"
              autocorrect="off"
              spellcheck="false"
              :class="{ erroInput: touched.telefone && msg.telefone }"
              :aria-invalid="(touched.telefone && !!msg.telefone) ? 'true' : 'false'"
              :aria-describedby="(touched.telefone && msg.telefone) ? 'erro-telefone' : undefined"
              @input="onTelInput"
              @blur="validarCampo('telefone')"
            />
            <p v-if="touched.telefone && msg.telefone" id="erro-telefone" class="erro-msg" aria-live="polite">
              {{ msg.telefone }}
            </p>
          </div>

          <!-- Ano/Turma -->
          <div class="field">
            <CustomSelect
              v-model="local.anoTurmaId"
              :options="anosTurmas"
              placeholder="Selecione Ano e Turma"
              aria-label="Ano e Turma"
              @blur="validarCampo('anoTurmaId')"
            />
            <p v-if="touched.anoTurmaId && msg.anoTurmaId" id="erro-ano" class="erro-msg" aria-live="polite">
              {{ msg.anoTurmaId }}
            </p>
          </div>

          <!-- Ações -->
          <div class="modal-btns">
            <button type="submit" class="btn-salvar" :disabled="disableSalvar">
              {{ salvando ? 'Salvando...' : (editando ? 'Salvar' : 'Cadastrar') }}
            </button>
            <button type="button" class="btn-cancelar" @click="onFechar">Cancelar</button>
          </div>
        </form>
      </div>
    </div>
  </transition>
</template>

<script setup>
/*
  ============================================================================
  🧠 Script — API & Fluxo
  ============================================================================
  Fluxo principal:
    - Ao abrir (show=true) → syncFromProps() popula o estado local, reseta erros e foca no modal.
    - Usuário digita: validações "live" por campo com mensagens e aria-*.
    - E-mail/CPF: checagens assíncronas (debounced) de duplicidade via props.checkEmail/checkCpf.
    - Submit: valida tudo, revalida duplicidades, normaliza payload e emite 'update:form' + 'salvar'.
    - Fechamento: clique fora, ESC global, ou botão Cancelar → 'fechar' + 'update:show=false'.
*/

import { ref, reactive, computed, watch, nextTick, onMounted, onBeforeUnmount } from 'vue'
import CustomSelect from './CustomSelect.vue'

/* --------------------------------------------------------------------------
   Diretiva local: readonly até o 1º foco (inibe popup do navegador)
-------------------------------------------------------------------------- */
/** Deixa o input `readonly` até receber o primeiro foco, reduzindo autofill/sugestões. */
const vNoAutocomplete = {
  mounted(el) {
    el.setAttribute('readonly', '')
    el.setAttribute('autocorrect', 'off')
    el.setAttribute('spellcheck', 'false')
    el.addEventListener('focus', () => el.removeAttribute('readonly'), { once: true })
  }
}

/* --------------------------------------------------------------------------
   Props & Emits
-------------------------------------------------------------------------- */
const props = defineProps({
  show: Boolean,
  editando: Boolean,
  form: { type: Object, default: () => ({}) },
  erros: { type: Object, default: () => ({}) },
  anosTurmas: { type: Array, default: () => [] },
  defaultAvatar: { type: String, default: '' },
  checkCpf: { type: Function, default: null },
  checkEmail: { type: Function, default: null }
})
const emit = defineEmits(['salvar', 'fechar', 'update:form', 'update:show'])

/* --------------------------------------------------------------------------
   Estado
-------------------------------------------------------------------------- */
/** Estado local do formulário (mutável somente no componente). */
const local = reactive({ id:null, nome:'', cpf:'', email:'', dataNascimento:'', telefone:'', fotoUrl:'', anoTurmaId:'' })

/** Campos tocados (controla exibição de erros) e mensagens por campo. */
const touched = reactive({ nome:false, cpf:false, email:false, dataNascimento:false, telefone:false, anoTurmaId:false })
const msg     = reactive({ nome:'', cpf:'', email:'', dataNascimento:'', telefone:'', anoTurmaId:'' })

/** Flags e refs auxiliares. */
const salvando = ref(false)
const titleId = 'modal-estudante'
const modalRef = ref(null)

/** Valor original (para evitar falsos positivos ao editar). */
const original = reactive({ cpf:'', email:'' })

/** UID único por montagem → utilizado para autocomplete/name section-<uid>. */
const uid = ref('')
onMounted(() => { uid.value = Math.random().toString(36).slice(2) })

/* --------------------------------------------------------------------------
   Computeds
-------------------------------------------------------------------------- */
const previewFoto  = computed(() => local.fotoUrl || props.defaultAvatar)
const disableSalvar= computed(() => salvando.value)

/* --------------------------------------------------------------------------
   Máscaras & Datas
-------------------------------------------------------------------------- */
/** Extrai apenas dígitos. */
const onlyDigits = s => String(s || '').replace(/\D/g, '')

/** Formata CPF conforme o usuário digita. */
const cpfMask = d => {
  const x = onlyDigits(d).slice(0, 11)
  return x.replace(/^(\d{3})(\d)/,'$1.$2')
          .replace(/^(\d{3})\.(\d{3})(\d)/,'$1.$2.$3')
          .replace(/^(\d{3})\.(\d{3})\.(\d{3})(\d{1,2})/,'$1.$2.$3-$4')
}

/** Formata telefone (BR) (xx) xxxxx-xxxx. */
const telMask = d => {
  const x = onlyDigits(d).slice(0,11)
  if(!x) return ''
  if(x.length<=2) return `(${x}`
  if(x.length<=7) return `(${x.slice(0,2)}) ${x.slice(2)}`
  return `(${x.slice(0,2)}) ${x.slice(2,7)}-${x.slice(7)}`
}

/** Máscara "dd/mm/aaaa". */
const dataMaskBR = s => {
  const d = onlyDigits(s).slice(0,8)
  if(!d) return ''
  if(d.length<=2) return d
  if(d.length<=4) return `${d.slice(0,2)}/${d.slice(2)}`
  return `${d.slice(0,2)}/${d.slice(2,4)}/${d.slice(4)}`
}

/** Helpers de ISO/BR + coerção de data inválida/futura para hoje. */
const isISO = s => /^\d{4}-\d{2}-\d{2}$/.test(String(s||''))
const isoToBR = iso => (isISO(iso) ? `${iso.slice(8,10)}/${iso.slice(5,7)}/${iso.slice(0,4)}` : iso)
const parseBrDateToISO = br => {
  const m = String(br||'').match(/^(\d{2})\/(\d{2})\/(\d{4})$/)
  return m ? `${m[3]}-${m[2]}-${m[1]}` : ''
}
const todayISO = () => { const d=new Date(); d.setHours(0,0,0,0); return `${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}` }
const todayBR = () => isoToBR(todayISO())
const isFutureISO = (iso) => { if(!iso) return false; const t=new Date(); t.setHours(0,0,0,0); return new Date(`${iso}T00:00:00`).getTime() > t.getTime() }
function isValidISODate(iso) {
  if (!isISO(iso)) return false
  const d = new Date(`${iso}T00:00:00`)
  if (isNaN(d.getTime())) return false
  const y = d.getUTCFullYear(), m = String(d.getUTCMonth()+1).padStart(2,'0'), da = String(d.getUTCDate()).padStart(2,'0')
  return `${y}-${m}-${da}` === iso
}
function coerceInvalidOrFutureToToday(br) {
  const iso = parseBrDateToISO(br)
  if (!iso || !isValidISODate(iso) || isFutureISO(iso)) return todayBR()
  return br
}

/* --------------------------------------------------------------------------
   E-mail
-------------------------------------------------------------------------- */
const allowedDomains = [
  'gmail.com','hotmail.com','outlook.com','live.com','icloud.com','yahoo.com','proton.me',
  'bol.com.br','uol.com.br','terra.com.br','yahoo.com.br','outlook.com.br'
]
const normalizeEmail = e => String(e||'').trim().toLowerCase()
const basicEmailOk = e => /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e)
function isValidEmailStrict(e){
  const v = normalizeEmail(e)
  if (!v || /\s/.test(v)) return false
  if (!basicEmailOk(v)) return false
  const domain = v.split('@')[1] || ''
  return allowedDomains.includes(domain)
}

/* --------------------------------------------------------------------------
   CPF
-------------------------------------------------------------------------- */
/** Validação de CPF (dígitos verificadores). */
const isValidCPF = cpf => {
  const s = onlyDigits(cpf)
  if (s.length!==11 || /^(\d)\1+$/.test(s)) return false
  let soma=0; for(let i=0;i<9;i++) soma+=+s[i]*(10-i)
  let resto=(soma*10)%11; if(resto===10) resto=0; if(resto!==+s[9]) return false
  soma=0; for(let i=0;i<10;i++) soma+=+s[i]*(11-i)
  resto=(soma*10)%11; if(resto===10) resto=0
  return resto===+s[10]
}

/* --------------------------------------------------------------------------
   Debounce
-------------------------------------------------------------------------- */
function debounce(fn, wait=350){ let t; return (...args)=>{ clearTimeout(t); t=setTimeout(()=>fn(...args), wait) } }

/* --------------------------------------------------------------------------
   Handlers: CPF
-------------------------------------------------------------------------- */
function onCpfInput(e){
  local.cpf = onlyDigits(e.target.value).slice(0,11)
  e.target.value = cpfMask(local.cpf)
  touched.cpf = true
  validarCampo('cpf')
  if (onlyDigits(local.cpf).length === 11 && isValidCPF(local.cpf)) checkCpfDuplicateDebounced()
}
const checkCpfDuplicateDebounced = debounce(async () => {
  if (!props.checkCpf) return
  const atual = onlyDigits(local.cpf)
  if (props.editando && atual === original.cpf) return
  const existe = await props.checkCpf(atual, local.id || null)
  if (existe) msg.cpf = 'Este CPF já está cadastrado para outro estudante.'
}, 220)
async function onCpfBlur(){
  validarCampo('cpf')
  if (msg.cpf) return
  if (props.checkCpf && onlyDigits(local.cpf).length === 11) {
    const atual = onlyDigits(local.cpf)
    if (props.editando && atual === original.cpf) return
    const existe = await props.checkCpf(atual, local.id || null)
    if (existe) msg.cpf = 'Este CPF já está cadastrado para outro estudante.'
  }
}

/* --------------------------------------------------------------------------
   Handlers: E-mail
-------------------------------------------------------------------------- */
const checkEmailDuplicateDebounced = debounce(async () => {
  if (!props.checkEmail) return
  const val = normalizeEmail(local.email)
  if (!isValidEmailStrict(val)) return
  if (props.editando && val === original.email) return
  const existe = await props.checkEmail(val, local.id || null)
  if (existe) msg.email = 'Este e-mail já está cadastrado para outro estudante.'
}, 250)

function onEmailInput () {
  touched.email = true
  const v = String(local.email || '')
  if (/\s/.test(v)) { msg.email = 'O e-mail não pode conter espaços.'; return }
  if (!v) { msg.email = ''; return }
  if (!basicEmailOk(v)) { msg.email = 'Digite um e-mail válido.'; return }
  const domain = v.split('@')[1]?.toLowerCase() || ''
  if (!allowedDomains.includes(domain)) { msg.email = 'Digite um e-mail válido.'; return }
  msg.email = ''
  checkEmailDuplicateDebounced()
}

async function onEmailBlur(){
  validarCampo('email')
  if (msg.email) return
  if (props.checkEmail) {
    const val = normalizeEmail(local.email)
    if (!isValidEmailStrict(val)) return
    if (props.editando && val === original.email) return
    const existe = await props.checkEmail(val, local.id || null)
    if (existe) msg.email = 'Este e-mail já está cadastrado para outro estudante.'
  }
}

/* --------------------------------------------------------------------------
   Handlers: Telefone / Data
-------------------------------------------------------------------------- */
function onTelInput(e){
  local.telefone = onlyDigits(e.target.value).slice(0,11)
  e.target.value = telMask(local.telefone)
  touched.telefone = true
  validarCampo('telefone')
}
function onDataInput(e){
  const masked = dataMaskBR(e.target.value).slice(0,10)
  local.dataNascimento = masked
  e.target.value = masked
  if (masked.length === 10) {
    const coerced = coerceInvalidOrFutureToToday(masked)
    if (coerced !== masked) {
      local.dataNascimento = coerced
      e.target.value = coerced
    }
  }
}
function onDataBlur(){
  touched.dataNascimento = true
  if (!local.dataNascimento) {
    msg.dataNascimento = 'Informe a data de nascimento.'
    return
  }
  const coerced = coerceInvalidOrFutureToToday(local.dataNascimento)
  local.dataNascimento = coerced
  msg.dataNascimento = ''
}

/* --------------------------------------------------------------------------
   UX helpers
-------------------------------------------------------------------------- */
function live(campo){ touched[campo] = true; validarCampo(campo) }
function abrirSeletorFoto(){ document.getElementById('foto-estudante')?.click() }
function onFotoChange(e){
  const file = e.target.files?.[0]
  if(!file) return
  if(file.size > 5*1024*1024){ return }
  const reader = new FileReader()
  reader.onload = evt => local.fotoUrl = evt.target.result
  reader.readAsDataURL(file)
}

/* --------------------------------------------------------------------------
   Validação por campo
-------------------------------------------------------------------------- */
function validarCampo(campo){
  switch(campo){
    case 'nome':
      msg.nome = !local.nome.trim() ? 'Informe o nome.' : ''
      break
    case 'cpf':
      msg.cpf  = !local.cpf ? 'Informe o CPF.' : (!isValidCPF(local.cpf) ? 'CPF inválido.' : '')
      break
    case 'email': {
      const v = String(local.email || '')
      if (!v) { msg.email = 'Informe o e-mail.'; break }
      if (/\s/.test(v)) { msg.email = 'O e-mail não pode conter espaços.'; break }
      if (!basicEmailOk(v)) { msg.email = 'Digite um e-mail válido.'; break }
      const domain = v.split('@')[1]?.toLowerCase() || ''
      msg.email = allowedDomains.includes(domain) ? '' : 'Digite um e-mail válido.'
      break
    }
    case 'dataNascimento':
      if (!local.dataNascimento) {
        msg.dataNascimento = 'Informe a data de nascimento.'
      } else {
        local.dataNascimento = coerceInvalidOrFutureToToday(local.dataNascimento)
        msg.dataNascimento = ''
      }
      break
    case 'telefone':
      msg.telefone = local.telefone && local.telefone.length!==11 ? 'Telefone inválido.' : ''
      break
    case 'anoTurmaId':
      msg.anoTurmaId = !local.anoTurmaId ? 'Selecione Ano/Turma.' : ''
      break
  }
}

/* --------------------------------------------------------------------------
   Submit
-------------------------------------------------------------------------- */
async function onSubmit(){
  Object.keys(touched).forEach(k => touched[k] = true)
  Object.keys(touched).forEach(c => validarCampo(c))

  // Duplicidade final
  if (!msg.cpf && props.checkCpf && onlyDigits(local.cpf).length === 11 && isValidCPF(local.cpf)) {
    const atual = onlyDigits(local.cpf)
    if (!(props.editando && atual === original.cpf)) {
      const existe = await props.checkCpf(atual, local.id || null)
      if (existe) msg.cpf = 'Este CPF já está cadastrado para outro estudante.'
    }
  }
  if (!msg.email && props.checkEmail) {
    const val = normalizeEmail(local.email)
    if (isValidEmailStrict(val) && !(props.editando && val === original.email)) {
      const existe = await props.checkEmail(val, local.id || null)
      if (existe) msg.email = 'Este e-mail já está cadastrado para outro estudante.'
    }
  }

  if (Object.values(msg).some(Boolean)) {
    nextTick(() => document.querySelector('.erroInput')?.focus())
    return
  }

  // Normaliza e envia
  salvando.value = true
  const normalizado = {
    ...local,
    cpf: onlyDigits(local.cpf),
    telefone: onlyDigits(local.telefone),
    email: normalizeEmail(local.email)
  }
  emit('update:form', normalizado)
  emit('salvar')
}

/* --------------------------------------------------------------------------
   Fechamento / ciclo de vida
-------------------------------------------------------------------------- */
function onFechar(){ emit('fechar'); emit('update:show', false) }
function onEsc(e){ if(e.key==='Escape' && props.show) onFechar() }

/** Copia props para estado local e reseta controles ao abrir/atualizar. */
function syncFromProps(){
  const f = { ...(props.form || {}) }
  const iso = f.data_nascimento || f.dataNascimento || ''
  const br  = isISO(iso) ? isoToBR(iso) : (f.dataNascimento || '')
  Object.assign(local, {
    id: f.id ?? null,
    nome: f.nome || '',
    cpf: f.cpf || '',
    email: f.email || '',
    dataNascimento: br || '',
    telefone: f.telefone || '',
    fotoUrl: f.foto_url || f.fotoUrl || '',
    anoTurmaId: f.anoTurmaId ?? f.ano_id ?? ''
  })
  original.cpf   = onlyDigits(local.cpf || '')
  original.email = normalizeEmail(local.email || '')
  Object.keys(touched).forEach(k => touched[k] = false)
  Object.keys(msg).forEach(k => msg[k] = '')
  salvando.value = false
  nextTick(() => modalRef.value?.focus())
}

/** Reage à abertura e a mudanças em `form`/`erros` enquanto visível. */
watch(() => props.show, v => { if(v) syncFromProps() })
watch(() => props.form, () => { if(props.show) syncFromProps() }, { deep:true })
watch(() => props.erros, (v) => {
  if (!props.show || !v) return
  const temErro =
    (typeof v.geral === 'string' && v.geral) ||
    Object.values(v).some(Boolean)
  if (temErro) salvando.value = false
}, { deep: true })

/** Keydown global (ESC) e sync inicial caso já inicie aberto. */
onMounted(() => { document.addEventListener('keydown', onEsc); if(props.show) syncFromProps() })
onBeforeUnmount(() => document.removeEventListener('keydown', onEsc))
</script>

<style scoped>
/* =============================================================================
   🎨 Estilos — EstudanteModal (organizado e documentado)
   -----------------------------------------------------------------------------
   Mantém os mesmos valores e ordem de regras. Apenas organiza, comenta e
   melhora a legibilidade (sem impacto funcional/visual).
   ========================================================================== */

/* ================= Overlay / Card ================= */
.modal-bg{
  position: fixed;
  inset: 0;
  background: rgba(0,0,0,.6);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 99;
}

.modal-card{
  background: #183765;
  border-radius: 15px;
  width: min(92vw, 540px);
  padding: 2rem;
  box-shadow: 0 12px 50px #0004;
  animation: pop .28s ease-out;
}

@keyframes pop{
  from { opacity: 0; transform: scale(.94) }
  to   { opacity: 1; transform: scale(1) }
}

.modal-title{
  color: #32e0ff;
  font-size: 1.4rem;
  font-weight: 800;
  margin-bottom: 12px;
  text-align: center;
}

/* ================= Avatar ================= */
.avatar-edit{
  display: flex;
  flex-direction: column;
  align-items: center;
  margin-bottom: 16px;
}

.avatar-img{
  width: 86px;
  height: 86px;
  border-radius: 50%;
  object-fit: cover;
  margin-bottom: 8px;
  border: 3px solid #36c5ff44;
  background: #193255;
  cursor: pointer;
}

.avatar-upload-text{
  color: #3bc7ff;
  font-weight: 700;
  cursor: pointer;
  background: none;
  border: none;
}

/* ================= Form & Fields ================= */
.form-grid{
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.field{
  display: flex;
  flex-direction: column;
}

input{
  width: 100%;
  padding: .66rem .95rem;
  border-radius: 8px;
  border: 1.2px solid #3b5998;
  background: #25447b;
  color: #fff;
  font-size: .97rem;
  outline: none;
  transition: border .18s, background .18s, box-shadow .18s;
}

input::placeholder{ color: #ffffff; }

input:focus{
  border-color: #3bc7ff;
  background: #295291;
  box-shadow: 0 0 0 3px rgba(60,193,255,.18);
}

/* Mensagem de erro — sempre abaixo do input, sem sobrepor */
.erroInput{
  border-color: #ff5b5b !important;
  background: #331c1c !important;
}

.erro-msg{
  color: #ff6b6b;
  font-size: .91rem;
  margin: 6px 2px 0;
  line-height: 1.15;
}

/* ================= Botões (padrão global) ================= */
.modal-btns{
  display: flex;
  gap: 12px;
  justify-content: center;
  margin-top: 4px;
}

.btn-salvar{
  padding: .62rem 1.09rem;
  border-radius: 7px;
  border: none;
  font-size: 1rem;
  font-weight: 700;
  background: linear-gradient(90deg,#32e0ff 30%, #2956a6 100%);
  background-size: 200% 100%;
  background-position: 0 0;
  color: #fff;
  cursor: pointer;
  transition: transform .17s, filter .17s, box-shadow .17s, background-position .35s;
  box-shadow: 0 6px 16px rgba(50,224,255,.15);
}

.btn-salvar:hover:not([disabled]),
.btn-salvar:focus-visible:not([disabled]){
  transform: translateY(-1px) scale(1.02);
  filter: brightness(1.06);
  background-position: 100% 0;
  box-shadow: 0 10px 24px rgba(50,224,255,.28);
  outline: none;
}

.btn-salvar:active:not([disabled]){
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
  box-shadow: 0 4px 12px rgba(50,224,255,.2);
}

.btn-salvar[disabled]{
  opacity: .65;
  cursor: not-allowed;
  filter: none;
  transform: none;
  box-shadow: none;
}

.btn-cancelar{
  padding: .62rem 1.09rem;
  border-radius: 7px;
  border: none;
  font-size: 1rem;
  font-weight: 700;
  background: #2b334b;
  color: #f64f61;
  cursor: pointer;
  transition: transform .16s, background .18s, color .18s, box-shadow .16s, filter .16s;
  box-shadow: 0 6px 16px rgba(15,25,45,.25);
}

.btn-cancelar:hover,
.btn-cancelar:focus-visible{
  background: #ff5b5b;
  color: #fff;
  transform: translateY(-1px);
  box-shadow: 0 10px 22px rgba(255,91,91,.25);
  outline: none;
}

.btn-cancelar:active{
  transform: translateY(0) scale(.98);
  filter: brightness(.98);
}
</style>
