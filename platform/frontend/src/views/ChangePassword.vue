<template>
  <div class="change-password-page">
    <div class="change-password-container">
      <div class="header">
        <h1 class="title">OpenCyberRange</h1>
        <p class="subtitle">{{ t('passwordChange.title') }}</p>
        <p class="message">{{ t('passwordChange.required') }}</p>
      </div>

      <form @submit.prevent="changePassword" class="form">
        <div class="form-group">
          <label for="currentPassword">{{ t('passwordChange.current') }}</label>
          <div class="input-wrapper">
            <input
              id="currentPassword"
              v-model="form.currentPassword"
              autocomplete="current-password"
              :type="showCurrentPassword ? 'text' : 'password'"
              :placeholder="t('passwordChange.currentPlaceholder')"
              class="form-input"
              required
            />
            <button
              type="button"
              aria-controls="currentPassword"
              :aria-label="showCurrentPassword ? t('auth.hidePassword') : t('auth.showPassword')"
              @click="showCurrentPassword = !showCurrentPassword"
              class="password-toggle"
            >
              <svg v-if="showCurrentPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/>
                <line x1="1" y1="1" x2="23" y2="23"/>
              </svg>
              <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/>
                <circle cx="12" cy="12" r="3"/>
              </svg>
            </button>
          </div>
        </div>

        <div class="form-group">
          <label for="newPassword">{{ t('passwordChange.new') }}</label>
          <div class="input-wrapper">
            <input
              id="newPassword"
              v-model="form.newPassword"
              autocomplete="new-password"
              :aria-invalid="Boolean(errors.newPassword)"
              :aria-describedby="errors.newPassword ? 'newPassword-error' : undefined"
              :type="showNewPassword ? 'text' : 'password'"
              :placeholder="t('passwordChange.newPlaceholder')"
              class="form-input"
              :class="{ 'error': errors.newPassword }"
              required
              @blur="validateNewPassword"
            />
            <button
              type="button"
              aria-controls="newPassword"
              :aria-label="showNewPassword ? t('auth.hidePassword') : t('auth.showPassword')"
              @click="showNewPassword = !showNewPassword"
              class="password-toggle"
            >
              <svg v-if="showNewPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/>
                <line x1="1" y1="1" x2="23" y2="23"/>
              </svg>
              <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/>
                <circle cx="12" cy="12" r="3"/>
              </svg>
            </button>
          </div>
          <p v-if="errors.newPassword" id="newPassword-error" class="error-message">{{ t(errors.newPassword) }}</p>
          <p v-else-if="form.newPassword && !errors.newPassword" class="help-text">
            {{ t('passwordChange.hint') }}
          </p>
        </div>

        <div class="form-group">
          <label for="confirmPassword">{{ t('passwordChange.confirmNew') }}</label>
          <div class="input-wrapper">
            <input
              id="confirmPassword"
              v-model="form.confirmPassword"
              autocomplete="new-password"
              :aria-invalid="Boolean(errors.confirmPassword)"
              :aria-describedby="errors.confirmPassword ? 'confirmPassword-error' : undefined"
              :type="showConfirmPassword ? 'text' : 'password'"
              :placeholder="t('passwordChange.confirmPlaceholder')"
              class="form-input"
              :class="{ 'error': errors.confirmPassword }"
              required
              @blur="validateConfirmPassword"
            />
            <button
              type="button"
              aria-controls="confirmPassword"
              :aria-label="showConfirmPassword ? t('auth.hidePassword') : t('auth.showPassword')"
              @click="showConfirmPassword = !showConfirmPassword"
              class="password-toggle"
            >
              <svg v-if="showConfirmPassword" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/>
                <line x1="1" y1="1" x2="23" y2="23"/>
              </svg>
              <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/>
                <circle cx="12" cy="12" r="3"/>
              </svg>
            </button>
          </div>
          <p v-if="errors.confirmPassword" id="confirmPassword-error" class="error-message">{{ t(errors.confirmPassword) }}</p>
        </div>

        <p v-if="errorMessage" role="alert" class="error-message">{{ errorMessage }}</p>
        <p v-if="successMessage" role="status" class="success-message">{{ successMessage }}</p>

        <button type="submit" :disabled="loading || Boolean(successMessage)" class="btn btn--primary">
          <span v-if="loading">{{ t('passwordChange.changing') }}</span>
          <span v-else>{{ t('passwordChange.submit') }}</span>
        </button>
      </form>
    </div>
  </div>
</template>

<script setup>
import { newPasswordError } from '../utils/passwordValidation.mjs'
import { formError } from '../utils/formError.mjs'
import { ref, reactive, onUnmounted } from 'vue'
import { useRouter } from 'vue-router'
import axios from '../api/axios'
import { useI18n } from 'vue-i18n'

const router = useRouter()
const { t } = useI18n({ useScope: 'global' })

const form = reactive({
  currentPassword: '',
  newPassword: '',
  confirmPassword: ''
})

const errors = reactive({
  newPassword: '',
  confirmPassword: ''
})

const showCurrentPassword = ref(false)
const showNewPassword = ref(false)
const showConfirmPassword = ref(false)
const loading = ref(false)
const errorMessage = ref('')
const successMessage = ref('')

const validateNewPassword = () => {
  errors.newPassword = form.newPassword ? newPasswordError(form.newPassword) : ''
}

const validateConfirmPassword = () => {
  errors.confirmPassword = ''
  if (!form.confirmPassword) return
  
  if (form.newPassword !== form.confirmPassword) {
    errors.confirmPassword = 'validation.passwordsMismatch'
  }
}

let redirectTimer
let leftPage = false
onUnmounted(() => { leftPage = true; clearTimeout(redirectTimer) })

const changePassword = async () => {
  if (loading.value || successMessage.value) return
  const submittingToken = localStorage.getItem('token')
  errorMessage.value = ''
  successMessage.value = ''
  
  // Validate
  validateNewPassword()
  validateConfirmPassword()
  
  if (errors.newPassword || errors.confirmPassword) {
    return
  }
  
  if (form.newPassword !== form.confirmPassword) {
    errorMessage.value = t('validation.passwordsMismatch')
    return
  }
  
  loading.value = true
  
  try {
    const { data } = await axios.post('/auth/change-password', {
      current_password: form.currentPassword,
      new_password: form.newPassword,
      confirm_password: form.confirmPassword
    }, { timeout: 15000 })
    if (typeof data?.message !== 'string' || !data.message.trim()) {
      if (localStorage.getItem('token') === submittingToken) errorMessage.value = t('passwordChange.unconfirmed')
      return
    }
    
    form.currentPassword = form.newPassword = form.confirmPassword = ''
    if (localStorage.getItem('token') !== submittingToken) return
    successMessage.value = t('passwordChange.success')
    
    // Update localStorage user object to clear must_change_password flag
    const user = JSON.parse(localStorage.getItem('user') || '{}')
    user.must_change_password = false
    localStorage.setItem('user', JSON.stringify(user))
    
    // Trigger App.vue reactivity update
    if (window.__updateAuthState) {
      window.__updateAuthState()
    }
    
    // Redirect after short delay
    if (leftPage) return
    redirectTimer = setTimeout(() => {
      if (localStorage.getItem('token') === submittingToken) router.push('/dashboard')
    }, 1500)
  } catch (error) {
    if (localStorage.getItem('token') !== submittingToken) return
    errorMessage.value = !error.response && error.request
      ? t('passwordChange.unconfirmed')
      : formError(error.response?.data?.detail, t('passwordChange.failed'))
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.change-password-page {
  min-height: 100vh;
  display: flex;
  align-items: center;
  justify-content: center;
  background: var(--bg-primary);
  padding: 2rem;
}

.change-password-container {
  background: var(--bg-secondary);
  border-radius: 12px;
  padding: 2.5rem;
  width: 100%;
  max-width: 450px;
  box-shadow: 0 20px 25px -5px rgba(0, 0, 0, 0.1), 0 10px 10px -5px rgba(0, 0, 0, 0.04);
}

.header {
  text-align: center;
  margin-bottom: 2rem;
}

.title {
  font-size: 2rem;
  font-weight: 700;
  color: var(--accent);
  margin-bottom: 0.5rem;
}

.subtitle {
  font-size: 1.25rem;
  font-weight: 600;
  color: var(--text-primary);
  margin-bottom: 0.5rem;
}

.message {
  font-size: 0.875rem;
  color: var(--text-secondary);
  margin-top: 0.5rem;
}

.form {
  display: flex;
  flex-direction: column;
  gap: 1.25rem;
}

.form-group {
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}

.form-group label {
  font-size: 0.875rem;
  font-weight: 500;
  color: #e2e8f0;
}

.input-wrapper {
  position: relative;
}

.form-input {
  width: 100%;
  padding: 0.75rem 2.5rem 0.75rem 1rem;
  background: var(--bg-primary);
  border: 1px solid var(--border-color);
  border-radius: 6px;
  color: var(--text-primary);
  font-size: 1rem;
  transition: all 0.2s ease;
}

.form-input:focus {
  outline: none;
  border-color: var(--accent);
  box-shadow: 0 0 0 3px var(--accent-bg);
}

.form-input.error {
  border-color: #dc2626;
}

.form-input::placeholder {
  color: var(--text-muted);
}

.password-toggle {
  position: absolute;
  right: 0.75rem;
  top: 50%;
  transform: translateY(-50%);
  background: none;
  border: none;
  color: var(--text-secondary);
  cursor: pointer;
  padding: 0.25rem;
  display: flex;
  align-items: center;
  transition: color 0.2s ease;
}

.password-toggle:hover {
  color: var(--text-primary);
}

.password-toggle svg {
  width: 20px;
  height: 20px;
}

.help-text {
  font-size: 0.75rem;
  color: var(--text-muted);
  margin-top: 0.25rem;
}

.error-message {
  font-size: 0.875rem;
  color: #dc2626;
  margin-top: 0.25rem;
}

.success-message {
  font-size: 0.875rem;
  color: #10b981;
  margin-top: 0.25rem;
}

.btn {
  padding: 0.75rem 1.5rem;
  border-radius: 6px;
  font-size: 1rem;
  font-weight: 600;
  cursor: pointer;
  transition: all 0.2s ease;
  border: none;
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
</style>

