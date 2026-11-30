// Keep protocol values separate from translated text used to display them.
export function timeRangePresets(t, { includeAll = false } = {}) {
  return [
    ...[1, 6, 24].map(count => ({ key: `${count}h`, label: t('timeRange.hours', { count }) })),
    { key: '7d', label: t('timeRange.days', { count: 7 }) },
    ...(includeAll ? [{ key: '', label: t('admin.all') }] : []),
    { key: 'custom', label: t('admin.custom') },
  ]
}

// New server settings/events remain readable even with an older UI catalog.
export function platformLabel({ t, te }, group, id, fallback) {
  const key = `${group}.${id}`
  return id && te(key) ? t(key) : fallback
}
