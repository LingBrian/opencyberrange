import axios from 'axios'
import { currentLocale } from '../utils/localePreference.mjs'

// Public forms need the selected UI language, but not a bearer token or 401 redirects.
const publicApi = axios.create()
publicApi.interceptors.request.use(config => {
  config.headers['Accept-Language'] = currentLocale()
  return config
})
export default publicApi
