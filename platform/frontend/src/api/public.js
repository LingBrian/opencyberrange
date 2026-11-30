import axios from 'axios'

// Public forms need the selected UI language, but not a bearer token or 401 redirects.
const publicApi = axios.create()
publicApi.interceptors.request.use(config => {
  config.headers['Accept-Language'] = localStorage.getItem('ocr_locale') === 'en-US' ? 'en-US' : 'zh-CN'
  return config
})
export default publicApi
