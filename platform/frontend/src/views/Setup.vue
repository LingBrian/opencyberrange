<template>
  <div class="setup-page">
    <div class="setup-container">
      <!-- Header -->
      <div class="setup-header">
        <img src="/ocr-logo-dark.png" alt="OpenCyberRange" class="setup-logo" />
        <div class="brand-section">
          <h1 class="brand-title">OpenCyberRange</h1>
        </div>
        <p class="setup-subtitle">{{ t('setup.title') }}</p>
      </div>

      <!-- Progress Steps -->
      <div class="steps-indicator" role="list" :aria-label="t('setup.title')">
        <div v-for="s in 4" :key="s" role="listitem" :aria-current="step === s ? 'step' : undefined" class="step" :class="{ 'step--active': step === s, 'step--done': step > s }">
          <div class="step-circle">{{ step > s ? '✓' : s }}</div>
          <span class="step-label">{{ t(stepLabels[s - 1]) }}</span>
        </div>
      </div>

      <!-- Error -->
      <div v-if="errorMessage" role="alert" class="error-message">{{ errorMessage }}</div>

      <!-- Step 1: Admin Account -->
      <div v-if="setupStatus !== 'ready'" class="setup-card">
        <p role="status">{{ setupStatus === 'failed' ? t('setup.statusUnavailable') : t('setup.checkingStatus') }}</p>
        <button v-if="setupStatus === 'failed'" type="button" @click="loadSetup">{{ t('setup.retryStatus') }}</button>
      </div>
      <div v-else-if="step === 1" class="setup-card">
        <h2 class="card-title">{{ t('setup.adminAccount') }}</h2>
        <p class="card-desc">{{ t('setup.adminAccountDesc') }}</p>
        <div class="form-group">
          <label class="form-label" for="setup-admin_username">{{ t('common.username') }}</label>
          <input v-model="form.admin_username" type="text" id="setup-admin_username" class="form-input" placeholder="admin" autocomplete="username" />
        </div>
        <div class="form-group">
          <label class="form-label" for="setup-admin_email">{{ t('common.email') }}</label>
          <input v-model="form.admin_email" type="email" id="setup-admin_email" class="form-input" placeholder="admin@example.com" autocomplete="email" />
        </div>
        <div class="form-group">
          <label class="form-label" for="setup-admin_password">{{ t('common.password') }}</label>
          <input v-model="form.admin_password" type="password" id="setup-admin_password" class="form-input" :placeholder="t('setup.minEight')" autocomplete="new-password" />
        </div>
        <div class="form-group">
          <label class="form-label" for="setup-confirm_password">{{ t('common.confirmPassword') }}</label>
          <input v-model="confirmPassword" type="password" id="setup-confirm_password" class="form-input" :placeholder="t('setup.repeatPassword')" autocomplete="new-password" />
        </div>
        <div class="form-group" v-if="tokenRequired">
          <label class="form-label" for="setup-setup_token">{{ t('setup.setupToken') }}</label>
          <input v-model="form.setup_token" type="password" id="setup-setup_token" class="form-input" :placeholder="t('setup.tokenPlaceholder')" autocomplete="off" />
          <p class="form-hint">{{ t('setup.tokenHint') }}</p>
        </div>
        <div class="card-actions">
          <button @click="validateStep2" class="btn btn--primary">{{ t('common.next') }}</button>
        </div>
      </div>

      <!-- Step 2: Security -->
      <div v-if="step === 2" class="setup-card">
        <h2 class="card-title">{{ t('setup.securitySettings') }}</h2>
        <p class="card-desc">{{ t('setup.securityDesc') }}</p>
        <div class="toggle-row">
          <div class="toggle-info">
            <span id="approval-label" class="toggle-label">{{ t('setup.requireApproval') }}</span>
            <span id="approval-desc" class="toggle-desc">{{ t('setup.approvalDesc') }}</span>
          </div>
          <button
            class="toggle-btn"
            role="switch" :aria-checked="form.require_approval" aria-labelledby="approval-label" aria-describedby="approval-desc"
            :class="form.require_approval ? 'toggle-btn--on' : 'toggle-btn--off'"
            @click="form.require_approval = !form.require_approval"
          >
            {{ form.require_approval ? t('common.on') : t('common.off') }}
          </button>
        </div>
        <div class="card-actions">
          <button @click="step = 1" class="btn btn--secondary">{{ t('common.back') }}</button>
          <button @click="step = 3" class="btn btn--primary">{{ t('common.next') }}</button>
        </div>
      </div>

      <!-- Step 3: Modules -->
      <div v-if="step === 3" class="setup-card">
        <h2 class="card-title">{{ t('setup.optionalModules') }}</h2>
        <p v-if="availableModules.length" class="card-desc">{{ t('setup.modulesDesc') }}</p>
        <p v-else class="card-desc">{{ t('setup.noModules') }}</p>
        <div
          v-for="(m, i) in availableModules"
          :key="m.id"
          class="toggle-row"
          :style="i < availableModules.length - 1 ? 'margin-bottom: 0.75rem;' : ''"
        >
          <div class="toggle-info">
            <span :id="`module-label-${i}`" class="toggle-label">{{ m.label }} {{ t('common.module') }}</span>
            <span :id="`module-desc-${i}`" class="toggle-desc">{{ m.description }}</span>
          </div>
          <button
            class="toggle-btn"
            role="switch" :aria-checked="Boolean(form['module_' + m.id])"
            :aria-labelledby="`module-label-${i}`" :aria-describedby="`module-desc-${i}`"
            :class="form['module_' + m.id] ? 'toggle-btn--on' : 'toggle-btn--off'"
            @click="form['module_' + m.id] = !form['module_' + m.id]"
          >
            {{ form['module_' + m.id] ? t('common.on') : t('common.off') }}
          </button>
        </div>
        <div class="card-actions">
          <button @click="step = 2" class="btn btn--secondary">{{ t('common.back') }}</button>
          <button @click="step = 4" class="btn btn--primary">{{ t('common.next') }}</button>
        </div>
      </div>

      <!-- Step 4: Review -->
      <div v-if="step === 4" class="setup-card">
        <h2 class="card-title">{{ t('setup.reviewComplete') }}</h2>
        <p class="card-desc">{{ t('setup.reviewDesc') }}</p>
        <div class="review-grid">
          <div class="review-item">
            <span class="review-label">{{ t('setup.adminUsername') }}</span>
            <span class="review-value">{{ form.admin_username }}</span>
          </div>
          <div class="review-item">
            <span class="review-label">{{ t('setup.adminEmail') }}</span>
            <span class="review-value">{{ form.admin_email }}</span>
          </div>
          <div class="review-item">
            <span class="review-label">{{ t('setup.requireApprovalShort') }}</span>
            <span class="review-value">{{ form.require_approval ? t('common.yes') : t('common.no') }}</span>
          </div>
          <div v-for="m in availableModules" :key="m.id" class="review-item">
            <span class="review-label">{{ m.label }} {{ t('common.module') }}</span>
            <span class="review-value">{{ form['module_' + m.id] ? t('common.enabled') : t('common.disabled') }}</span>
          </div>
        </div>
        <div class="card-actions">
          <button @click="step = 3" class="btn btn--secondary">{{ t('common.back') }}</button>
          <button @click="completeSetup" class="btn btn--primary" :disabled="loading">
            {{ loading ? t('setup.settingUp') : t('setup.completeSetup') }}
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup>
import { newPasswordError } from '../utils/passwordValidation.mjs'
import { InvalidSessionResponse, SessionStorageUnavailable, storeSession } from '../utils/storeSession.mjs'
import { formError } from '../utils/formError.mjs'
import { computed, ref, reactive, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import axios from '../api/public'
import { useI18n } from 'vue-i18n'

const router = useRouter()
const { t } = useI18n({ useScope: 'global' })

const step = ref(1)
const loading = ref(false)
const validationKey = ref('')
const serverError = ref('')
const errorMessage = computed(() => validationKey.value ? t(validationKey.value) : serverError.value)
const confirmPassword = ref('')
const stepLabels = ['setup.account', 'setup.security', 'setup.modules', 'setup.review']
const availableModules = ref([])
const tokenRequired = ref(false)

const form = reactive({
  admin_username: '',
  admin_email: '',
  admin_password: '',
  require_approval: true,
  setup_token: '',
})

const ShieldIcon = {
  template: `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
    <path d="M12 2L3 7V12C3 16.97 7.02 21.45 12 22C16.98 21.45 21 16.97 21 12V7L12 2Z"/>
  </svg>`
}

const setupStatus = ref('checking')
const loadSetup = async () => {
  setupStatus.value = 'checking'
  try {
    const { data } = await axios.get('/api/setup/status', { timeout: 10000 })
    if (typeof data?.setup_complete !== 'boolean') throw new Error('Invalid setup status')
    if (data.setup_complete) {
      await router.replace('/login')
      return
    }
    if (typeof data.setup_token_required !== 'boolean') throw new Error('Invalid setup token status')
    tokenRequired.value = data.setup_token_required
    // An unavailable catalog is not the same as an edition with no modules.
    const { data: cfg } = await axios.get('/api/setup/config', { timeout: 10000 })
    if (!Array.isArray(cfg?.available_modules)) throw new Error('Invalid setup catalog')
    availableModules.value = cfg.available_modules
    for (const m of availableModules.value) {
      if (form['module_' + m.id] === undefined) form['module_' + m.id] = false
    }
    setupStatus.value = 'ready'
  } catch {
    setupStatus.value = 'failed'
  }
}
onMounted(loadSetup)

const validateStep2 = () => {
  validationKey.value = ''
  serverError.value = ''
  const usernameLength = Array.from(form.admin_username || '').length
  if (usernameLength < 3 || usernameLength > 50) {
    validationKey.value = 'validation.usernameLength'
    return
  }
  // Mirror the backend's email rule (pydantic EmailStr) so a bad address is
  // caught here on step 1 rather than with a raw 422 on the final step. The
  // server rejects special-use / reserved domains (.local, .localhost,
  // .example, .invalid, .test) and anything without a real dotted domain.
  const email = (form.admin_email || '').trim()
  const emailShape = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/
  const reservedTld = /\.(local|localhost|example|invalid|test)$/i
  if (!email || !emailShape.test(email)) {
    validationKey.value = 'validation.emailValid'
    return
  }
  if (reservedTld.test(email)) {
    validationKey.value = 'validation.emailReserved'
    return
  }
  const passwordError = newPasswordError(form.admin_password || '')
  if (passwordError) {
    validationKey.value = passwordError
    return
  }
  if (form.admin_password !== confirmPassword.value) {
    validationKey.value = 'validation.passwordsMismatch'
    return
  }
  if (tokenRequired.value && !form.setup_token.trim()) {
    validationKey.value = 'setup.tokenRequired'
    return
  }
  step.value = 2
}

const completeSetup = async () => {
  if (loading.value) return
  loading.value = true
  validationKey.value = ''
  serverError.value = ''
  try {
    const { data } = await axios.post('/api/setup/complete', form, { timeout: 15000 })

    // Store token and user for immediate login
    storeSession(data)

    // Update auth state if available
    if (window.__updateAuthState) {
      window.__updateAuthState()
    }

    // Start a fresh application session after creating the first administrator.
    window.location.href = '/admin'
  } catch (error) {
    if (error instanceof SessionStorageUnavailable) validationKey.value = 'auth.storageUnavailable'
    else if (error instanceof InvalidSessionResponse || (!error.response && error.request)) {
      // The server may already have committed setup. Do not retry automatically.
      validationKey.value = 'setup.sessionUnavailable'
    } else {
      serverError.value = formError(error.response?.data?.detail, '')
      if (!serverError.value) validationKey.value = 'setup.failed'
    }
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.setup-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--bg-primary);
  padding: 2rem 1rem;
}

.setup-container {
  width: 100%;
  max-width: 540px;
  display: flex;
  flex-direction: column;
  gap: 1.5rem;
}

.setup-header {
  text-align: center;
}
.setup-logo {
  height: 72px;
  width: auto;
  margin: 0 auto 0.75rem;
  display: block;
}

.brand-section {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 0.75rem;
  margin-bottom: 0.5rem;
}

.brand-icon {
  width: 32px;
  height: 32px;
  color: var(--accent);
}

.brand-title {
  font-size: 1.875rem;
  font-weight: 700;
  color: var(--text-primary);
}

.setup-subtitle {
  color: var(--text-secondary);
  font-size: 0.9375rem;
}

/* Steps indicator */
.steps-indicator {
  display: flex;
  justify-content: center;
  gap: 2rem;
}

.step {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.375rem;
}

.step-circle {
  width: 32px;
  height: 32px;
  border-radius: 50%;
  display: flex;
  align-items: center;
  justify-content: center;
  font-size: 0.8125rem;
  font-weight: 600;
  background: var(--bg-tertiary);
  color: var(--text-secondary);
  border: 2px solid var(--nav-label);
  transition: all 0.2s;
}

.step--active .step-circle {
  background: var(--accent);
  color: white;
  border-color: var(--accent);
}

.step--done .step-circle {
  background: var(--success);
  color: white;
  border-color: var(--success);
}

.step-label {
  font-size: 0.6875rem;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.05em;
}

.step--active .step-label {
  color: var(--accent);
}

/* Cards */
.setup-card {
  background: var(--bg-secondary);
  border: 1px solid var(--border-color);
  border-radius: 12px;
  padding: 2rem;
}

.card-title {
  font-size: 1.25rem;
  font-weight: 600;
  color: var(--text-primary);
  margin-bottom: 0.25rem;
}

.card-desc {
  color: var(--text-secondary);
  font-size: 0.875rem;
  margin-bottom: 1.5rem;
}

.form-group {
  margin-bottom: 1rem;
}

.form-label {
  display: block;
  font-size: 0.875rem;
  font-weight: 500;
  color: var(--text-primary);
  margin-bottom: 0.375rem;
}

.form-input {
  width: 100%;
  padding: 0.75rem 1rem;
  background: var(--bg-primary);
  border: 1px solid var(--border-color);
  border-radius: 6px;
  color: var(--text-primary);
  font-size: 0.9375rem;
  transition: border-color 0.2s;
}

.form-input:focus {
  outline: none;
  border-color: var(--accent);
  box-shadow: 0 0 0 3px var(--accent-bg);
}

.form-input::placeholder {
  color: var(--text-muted);
}

/* Toggle */
.toggle-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
  padding: 1rem;
  background: var(--bg-primary);
  border-radius: 8px;
  border: 1px solid var(--border-color);
}

.toggle-info {
  display: flex;
  flex-direction: column;
  gap: 0.25rem;
}

.toggle-label {
  font-size: 0.9375rem;
  font-weight: 500;
  color: var(--text-primary);
}

.toggle-desc {
  font-size: 0.8125rem;
  color: var(--text-muted);
}

.toggle-btn {
  padding: 0.375rem 1rem;
  border-radius: 6px;
  font-size: 0.75rem;
  font-weight: 600;
  border: 1px solid;
  cursor: pointer;
  min-width: 50px;
  transition: all 0.2s;
}

.toggle-btn--on {
  background: rgba(34, 197, 94, 0.15);
  color: var(--success);
  border-color: var(--success);
}

.toggle-btn--off {
  background: rgba(100, 116, 139, 0.15);
  color: var(--text-secondary);
  border-color: var(--nav-label);
}

/* Review */
.review-grid {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
}

.review-item {
  display: flex;
  justify-content: space-between;
  padding: 0.75rem 1rem;
  background: var(--bg-primary);
  border-radius: 6px;
  border: 1px solid var(--border-color);
}

.review-label {
  font-size: 0.875rem;
  color: var(--text-secondary);
}

.review-value {
  font-size: 0.875rem;
  font-weight: 500;
  color: var(--text-primary);
}

/* Actions */
.card-actions {
  display: flex;
  justify-content: flex-end;
  gap: 0.75rem;
  margin-top: 1.5rem;
}

.btn {
  padding: 0.625rem 1.5rem;
  border-radius: 6px;
  font-size: 0.875rem;
  font-weight: 600;
  cursor: pointer;
  border: none;
  transition: all 0.2s;
}

.btn--primary {
  background: var(--accent);
  color: white;
}

.btn--primary:hover:not(:disabled) {
  background: #2563eb;
}


.btn--primary:disabled {
  opacity: 0.6;
  cursor: not-allowed;
}

.btn--secondary {
  background: transparent;
  color: var(--text-secondary);
  border: 1px solid var(--nav-label);
}

.btn--secondary:hover {
  background: var(--bg-tertiary);
  color: var(--hover-text);
}

.error-message {
  background: #7f1d1d;
  border: 1px solid #991b1b;
  color: #fecaca;
  padding: 0.75rem 1rem;
  border-radius: 6px;
  font-size: 0.875rem;
  text-align: center;
}

@media (max-width: 640px) {
  .setup-container {
    max-width: 100%;
  }
  .setup-card {
    padding: 1.5rem;
  }
  .steps-indicator {
    gap: 1rem;
  }
  .step-label {
    display: none;
  }
}
</style>
