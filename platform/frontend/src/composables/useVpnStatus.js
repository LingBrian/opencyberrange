import { ref } from 'vue'
import { useI18n } from 'vue-i18n'
import axios from '../api/axios'

/**
 * Shared composable for VPN status
 * Ensures Dashboard and Profile pages use the exact same data and logic
 */
export function useVpnStatus() {
  const { t } = useI18n()
  const statusKnown = ref(false)
  const vpnStatus = ref({
    // Platform-wide VPN switch (Admin > Settings > VPN). Assume on until the
    // first response so an admin-disabled platform is the only thing that
    // greys the download, not a slow request.
    enabled: true,
    has_config: false,
    vpn_registered: false,
    vpn_connected: false,
    client_ip: null
  })

  const loadVpnStatus = async () => {
    try {
      const response = await axios.get('/labs/vpn-status', { timeout: 8000 })
      const data = response.data
      if (typeof data?.has_config !== 'boolean' ||
          ['enabled', 'vpn_registered', 'vpn_connected'].some(key => key in data && typeof data[key] !== 'boolean')) {
        throw new Error('Invalid VPN status response')
      }
      statusKnown.value = true
      vpnStatus.value = {
        enabled: response.data?.enabled !== false,
        has_config: response.data?.has_config || false,
        vpn_registered: response.data?.vpn_registered || false,
        vpn_connected: response.data?.vpn_connected || false,
        client_ip: response.data?.client_ip || null
      }
    } catch {
      // Axios errors can contain bearer headers; do not log the request object.
      // An unavailable probe proves neither that the tunnel is down nor that
      // the administrator re-enabled a previously disabled download.
      statusKnown.value = false
      vpnStatus.value = {
        enabled: vpnStatus.value.enabled,
        has_config: false,
        vpn_registered: false,
        vpn_connected: false,
        client_ip: null
      }
    }
  }

  // Focus, visibility changes and the polling timer can request the same
  // snapshot. Share only the in-flight request, scoped to this view instance.
  let pending = null
  const fetchVpnStatus = () => {
    if (!pending) pending = loadVpnStatus().finally(() => { pending = null })
    return pending
  }

  // Get VPN status text - same logic for both pages. "Connected" means a live
  // WireGuard handshake (vpn_connected); "Registered" alone only means the
  // config was activated once, so call out the missing tunnel explicitly.
  const getVpnStatusText = () => {
    if (!statusKnown.value) return t('vpn.statusUnknown')
    if (!vpnStatus.value.has_config) {
      return t('vpn.notDownloaded')
    }
    if (vpnStatus.value.vpn_connected) {
      return t('rangebox.connected')
    }
    if (vpnStatus.value.vpn_registered) {
      return t('vpn.registeredDown')
    }
    return t('vpn.notRegistered')
  }

  // Get VPN status CSS class - same logic for both pages. Only a live tunnel
  // earns the green "ready" state; a registered-but-disconnected config shows
  // as pending so students notice the tunnel is not actually up.
  const getVpnStatusClass = () => {
    if (vpnStatus.value.has_config && vpnStatus.value.vpn_connected) {
      return 'vpn-status__value--ready'
    }
    return 'vpn-status__value--pending'
  }

  // Check if VPN is registered (for Profile page "Yes/No" display)
  const isVpnRegistered = () => {
    return vpnStatus.value.has_config && vpnStatus.value.vpn_registered
  }

  // Check if the tunnel is actually up right now
  const isVpnConnected = () => {
    return vpnStatus.value.has_config && vpnStatus.value.vpn_connected
  }

  // Note: the old setupAutoRefresh helper was removed; it duplicated the
  // usePoll composable and no view imported it. Use usePoll for refresh loops.

  return {
    statusKnown,
    vpnStatus,
    fetchVpnStatus,
    getVpnStatusText,
    getVpnStatusClass,
    isVpnRegistered,
    isVpnConnected
  }
}

