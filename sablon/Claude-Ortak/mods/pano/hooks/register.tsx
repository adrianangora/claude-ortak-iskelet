import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { Anlik, Oturum, Proje, ProjeAnlik, Sekme, SonOturum, Suzgec } from '../types'

const PANE = 'pano'
const TITLE = 'Pano'
const POLL_MS = 30_000
const FRESH_DONE_MS = 30 * 60_000 // bitti, bakılmadı: son 30 dk içinde duran
const STALE_MS = 7 * 24 * 3600_000 // eski: 7 günden uzun sessiz
const COLLAPSE_MS = 3 * 24 * 3600_000 // 3 günden uzun sessiz grup kapalı başlar
const UNGROUPED = 'Grupsuz'
// Masaüstü düğmenin içindeki yazı rengini siler; renk kutuya verilir.
const GREEN = '#1D9E75'
const AMBER = '#BA7517'
const BLUE = '#378ADD'
const CLAY = '#D85A30'
const GRAY = '#888780'
const RED = '#E24B4A'
const PURPLE = '#7F77DD'
const PROJECT_POLL_MS = 5 * 60_000

const snapshot = atom({ plugin: 'pano', key: 'snapshot' } as const, { sessions: [], fetchedAt: 0 } as Anlik, {
  shape: 'snapshot-1',
})
const toggled = atom({ plugin: 'pano', key: 'toggled' } as const, {} as Record<string, boolean>, {
  shape: 'toggled-1',
})
// Şeritteki sayıya tıklayınca panel yalnız o türü listeler.
const filter = atom({ plugin: 'pano', key: 'filter' } as const, 'all' as Suzgec, { shape: 'filter-1' })
const FILTER_TITLE: Record<Exclude<Suzgec, 'all'>, string> = {
  run: 'Çalışan oturumlar',
  done: 'Son 30 dakikada bitenler',
  ungrouped: 'Grupsuz oturumlar',
}

// Panelde iki sekme: canlı oturumlar ve projeler (Bilgi kasasındaki kartlar).
const tab = atom({ plugin: 'pano', key: 'tab' } as const, 'oturum' as Sekme, { shape: 'tab-1' })
const projeler = atom({ plugin: 'pano', key: 'projeler' } as const, { projects: [], fetchedAt: 0 } as ProjeAnlik, {
  shape: 'projeler-1',
})

async function showPane($: EngineInterface, f: Suzgec): Promise<void> {
  await update($, filter, () => f)
  await update($, tab, () => 'oturum')
  await $.ui.open({ id: PANE, title: TITLE, focus: true })
}

async function showProjects($: EngineInterface): Promise<void> {
  await update($, tab, () => 'proje')
  await $.ui.open({ id: PANE, title: TITLE, focus: true })
  void refreshProjects($)
}

type Raw = {
  sessionId: string
  title?: string
  isRunning?: boolean
  lastActivityAt?: string
  group?: { name: string } | null
  startedBy?: string
  link?: string
}

function age(ms: number): string {
  const m = Math.floor(ms / 60_000)
  if (m < 2) return 'şimdi'
  if (m < 60) return `${m} dk`
  const h = Math.floor(m / 60)
  if (h < 24) return `${h} sa`
  return `${Math.floor(h / 24)} gün`
}

type Durum = 'run' | 'done' | 'idle' | 'old'
function durum(s: Oturum, now: number): Durum {
  if (s.isRunning) return 'run'
  const quiet = now - s.lastActivityAt
  if (quiet < FRESH_DONE_MS) return 'done'
  if (quiet > STALE_MS) return 'old'
  return 'idle'
}

async function refresh($: EngineInterface): Promise<void> {
  try {
    const res = await $.mcp.call('ccd_session_mgmt', 'list_sessions', { limit: 100 })
    const block = res.content.find(c => c.type === 'text') as { text?: string } | undefined
    if (res.isError || !block?.text) throw new Error(block?.text ?? 'boş yanıt')
    const rows = JSON.parse(block.text) as Raw[]
    const sessions: Oturum[] = rows.map(r => ({
      id: r.sessionId,
      title: r.title ?? r.sessionId,
      group: r.group?.name?.trim() ?? null,
      isRunning: r.isRunning === true,
      lastActivityAt: r.lastActivityAt ? Date.parse(r.lastActivityAt) : 0,
      startedBy: r.startedBy,
      link: r.link,
    }))
    await update($, snapshot, () => ({ sessions, fetchedAt: Date.now() }))
  } catch (err) {
    await update($, snapshot, prev => ({ ...prev, error: String(err).slice(0, 160) }))
  }
}

// ---- Projeler: Claude-Ortak/Bilgi/Projeler.md ve projeler/*.md ----
// Mod Drive'daki Claude-Ortak/mods/pano klasöründen okunur; kasa iki üst klasörde.
// Bulut kökü (Google Drive, iCloud, Dropbox, OneDrive) ne olursa olsun yollar buradan türetilir.
type RawAll = Raw & { cwd?: string; isArchived?: boolean }

function roots($: EngineInterface): { bilgi: string; drive: string; home: string } {
  const root = $.plugin.root.replace(/\/+$/, '')
  const ortak = root.slice(0, root.lastIndexOf('/Claude-Ortak/') + '/Claude-Ortak'.length)
  const drive = ortak.slice(0, ortak.lastIndexOf('/'))
  const i = root.search(/\/Library\/(CloudStorage|Mobile Documents)\//)
  return { bilgi: `${ortak}/Bilgi`, drive, home: i > 0 ? root.slice(0, i) : '' }
}

// Kartın Yol satırındaki `...` yollarını mutlak yola çevirir.
function cardPaths(line: string, r: { drive: string; home: string }): string[] {
  const out: string[] = []
  for (const m of line.matchAll(/`([^`]+)`/g)) {
    let p = (m[1] ?? '').trim()
    if (p.startsWith('~/')) p = r.home + p.slice(1)
    else if (/^(Drive('ım)?|Bulut)\//.test(p)) p = r.drive + p.slice(p.indexOf('/'))
    else if (!p.startsWith('/')) continue
    p = p.replace(/\/+$/, '')
    if (p.length > 3) out.push(p)
  }
  return out
}

function parseDate(t: string): number {
  const m = t.match(/(\d{1,2})\.(\d{1,2})\.(\d{4})/)
  return m ? Date.UTC(Number(m[3]), Number(m[2]) - 1, Number(m[1])) : 0
}

async function refreshProjects($: EngineInterface): Promise<void> {
  try {
    const r = roots($)
    const index = await $.fs.read(`${r.bilgi}/Projeler.md`)
    const res = await $.mcp.call('ccd_session_mgmt', 'list_sessions', { limit: 200, include_archived: true })
    const block = res.content.find(c => c.type === 'text') as { text?: string } | undefined
    const rows = !res.isError && block?.text ? (JSON.parse(block.text) as RawAll[]) : []

    type Kart = Proje & { paths: string[]; group?: string; keys: string[] }
    const cards: Kart[] = []
    let section = ''
    for (const line of index.split('\n')) {
      if (line.startsWith('## Kart şablonu')) break
      const h = line.match(/^###\s+(.+)/)
      if (h) { section = (h[1] ?? '').trim(); continue }
      const c = line.match(/^- \[\[([^\]]+)\]\]\s*(?:—\s*(.*))?/)
      if (!c) continue
      const name = (c[1] ?? '').trim()
      const cardPath = `${r.bilgi}/projeler/${name}.md`
      let text = ''
      try { text = await $.fs.read(cardPath) } catch { /* kart yok */ }
      const field = (k: string) => text.match(new RegExp(`^- \\*\\*${k}:\\*\\*\\s*(.*)$`, 'm'))?.[1] ?? ''
      const durum = field('Durum')
      cards.push({
        name, section, desc: (c[2] ?? '').trim(), cardPath,
        durumDate: parseDate(durum),
        durumText: durum.replace(/^[^—]*—\s*/, '').trim() || durum,
        open: 0,
        paths: cardPaths(field('Yol'), r),
        group: field('Oturum grubu').trim() || undefined,
        keys: field('Oturum anahtarı').split(',').map(k => k.trim().toLocaleLowerCase('tr')).filter(Boolean),
      })
    }

    // Öncelik: başlıkta Oturum anahtarı > en uzun Yol eşleşmesi > Oturum grubu.
    for (const s of rows) {
      const cwd = (s.cwd ?? '').replace(/\/+$/, '')
      const title = (s.title ?? '').toLocaleLowerCase('tr')
      let best: Kart | undefined = cards.find(k => k.keys.some(key => title.includes(key)))
      let bestLen = best ? Infinity : 0
      for (const k of cards) {
        for (const p of k.paths) {
          if ((cwd === p || cwd.startsWith(p + '/')) && p.length > bestLen) { best = k; bestLen = p.length }
        }
      }
      if (!best && s.group?.name) best = cards.find(k => k.group && k.group === s.group?.name.trim())
      if (!best) continue
      const at = s.lastActivityAt ? Date.parse(s.lastActivityAt) : 0
      if (!s.isArchived) best.open++
      const cand: SonOturum = {
        title: s.title ?? s.sessionId, link: s.link, archived: s.isArchived === true, running: s.isRunning === true, at,
      }
      // Açık oturum arşivdekinden önce gelir; sonra en yenisi.
      const cur = best.last
      if (!cur || (cur.archived && !cand.archived) || (cur.archived === cand.archived && at > cur.at)) best.last = cand
    }
    const projects: Proje[] = cards.map(({ paths: _p, group: _g, keys: _k, ...k }) => k)
    await update($, projeler, () => ({ projects, fetchedAt: Date.now() }))
  } catch (err) {
    await update($, projeler, prev => ({ ...prev, error: String(err).slice(0, 160) }))
  }
}

async function openUrl($: EngineInterface, url: string, what: string): Promise<void> {
  try {
    const r = await $.process.run(['open', url], { timeoutMs: 10_000 })
    if (r.exitCode !== 0) $.ui.toast(`Açılamadı: ${what}`)
  } catch {
    $.ui.toast(`Açılamadı: ${what}`)
  }
}

function openCard($: EngineInterface, p: Proje): Promise<void> {
  return openUrl($, `obsidian://open?path=${encodeURIComponent(p.cardPath)}`, p.name)
}

// Masaüstü uygulaması kendi başlatmadığı oturumları araçla açtırmıyor;
// claude:// bağlantısını macOS'un `open` komutuyla uygulamaya veriyoruz.
async function openSession($: EngineInterface, s: Oturum): Promise<void> {
  if (!s.link) return
  try {
    const r = await $.process.run(['open', s.link], { timeoutMs: 10_000 })
    if (r.exitCode !== 0) $.ui.toast(`Açılamadı: ${s.title}`)
  } catch {
    $.ui.toast(`Açılamadı: ${s.title}`)
  }
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({ name: 'pano', description: 'Pano panelini aç ve oturum listesini yenile' })
    // Panel kendiliğinden açılmaz; şeritteki "Pano" düğmesi ya da /pano açar.
    void refresh($)
    $.clock.every(POLL_MS, () => void refresh($))
    void refreshProjects($)
    $.clock.every(PROJECT_POLL_MS, () => void refreshProjects($))
    return next(e)
  })

  on('command.run', { command: 'pano' }, async $ => {
    await $.ui.open({ id: PANE, title: TITLE })
    await refresh($)
    void refreshProjects($)
    return { text: 'Pano açıldı ve yenilendi.' }
  })

  // Yazma kutusunun üstündeki şerit: diğer panellerle yer kavgasına girmez.
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (e.props.hasSurvey) return next(e)
    const snap = await read($, snapshot)
    if (snap.fetchedAt === 0 && !snap.error) return next(e)
    const { Box, Text, Button } = $.ui.resolve(e)
    const now = Date.now()
    const run = snap.sessions.filter(s => durum(s, now) === 'run')
    const done = snap.sessions.filter(s => durum(s, now) === 'done')
    const ungrouped = snap.sessions.filter(s => s.group === null).length
    const short = (t: string) => (t.length > 28 ? t.slice(0, 27) + '…' : t)
    const chip = (s: Oturum, color: string) => (
      <Box key={`chip:${s.id}`} borderStyle="round" borderColor={color} paddingX={1} flexDirection="row" gap={1}>
        <Text color={color}>●</Text>
        <Button key={`band:${s.id}`} plain onPress={() => void openSession($, s)}>{short(s.title)}</Button>
      </Box>
    )
    const shown = [...run.slice(0, 3).map(s => chip(s, GREEN)), ...done.slice(0, 2).map(s => chip(s, AMBER))]
    const more = run.length + done.length - shown.length

    return (
      <Box flexDirection="row" gap={2} flexWrap="wrap" alignItems="center">
        <Box borderStyle="round" borderColor={CLAY} paddingX={1}>
          <Button key="band:open" plain onPress={() => void showPane($, 'all')}>▦ Pano</Button>
        </Box>
        <Box borderStyle="round" borderColor={PURPLE} paddingX={1}>
          <Button key="band:projects" plain onPress={() => void showProjects($)}>◆ Projeler</Button>
        </Box>
        <Box backgroundColor={GREEN} paddingX={1}>
          <Button key="band:run" plain onPress={() => void showPane($, 'run')}>{`${run.length} çalışıyor`}</Button>
        </Box>
        <Box backgroundColor={AMBER} paddingX={1}>
          <Button key="band:done" plain onPress={() => void showPane($, 'done')}>{`${done.length} yeni bitti`}</Button>
        </Box>
        {ungrouped > 0 && (
          <Box backgroundColor={BLUE} paddingX={1}>
            <Button key="band:ungrouped" plain onPress={() => void showPane($, 'ungrouped')}>{`${ungrouped} grupsuz`}</Button>
          </Box>
        )}
        {shown}
        {more > 0 && <Text dimColor>+{more}</Text>}
        {snap.error && <Text color={RED}>liste alınamadı</Text>}
      </Box>
    )
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Text, Button } = $.ui.resolve(e)
    const snap = await read($, snapshot)
    const open = await read($, toggled)
    const f = await read($, filter)
    const now = Date.now()
    const width = Math.max(20, (e.props.bodyColumns ?? 40) - 12)
    const cut = (t: string, n: number) => (t.length > n ? t.slice(0, n - 1) + '…' : t)

    const all = snap.sessions
    const counts = { run: 0, done: 0, ungrouped: 0 }
    for (const s of all) {
      const d = durum(s, now)
      if (d === 'run') counts.run++
      if (d === 'done') counts.done++
      if (s.group === null) counts.ungrouped++
    }

    // Widget (küçültülmüş) yerinde yalnız özet
    if (e.props.placement === 'widget') {
      return (
        <Box flexDirection="column">
          <Text color={GREEN}>● {counts.run} çalışıyor</Text>
          <Text color={AMBER}>● {counts.done} yeni bitti</Text>
        </Box>
      )
    }

    const sekme = await read($, tab)
    const tabBar = (
      <Box flexDirection="row" gap={2}>
        <Box borderStyle="round" borderColor={sekme === 'oturum' ? CLAY : GRAY} paddingX={1}>
          <Button key="tab:oturum" plain dimColor={sekme !== 'oturum'} onPress={() => void update($, tab, () => 'oturum')}>
            ▦ Oturumlar
          </Button>
        </Box>
        <Box borderStyle="round" borderColor={sekme === 'proje' ? PURPLE : GRAY} paddingX={1}>
          <Button key="tab:proje" plain dimColor={sekme !== 'proje'} onPress={() => void showProjects($)}>
            ◆ Projeler
          </Button>
        </Box>
      </Box>
    )

    if (sekme === 'proje') {
      const pj = await read($, projeler)
      const sections = new Map<string, Proje[]>()
      for (const p of pj.projects) sections.set(p.section, [...(sections.get(p.section) ?? []), p])
      const DAY = 24 * 3600_000
      const pdot = (p: Proje) =>
        p.last?.running ? <Text color={GREEN}>●</Text>
        : p.last && !p.last.archived && now - p.last.at < 7 * DAY ? <Text color={AMBER}>●</Text>
        : p.open > 0 ? <Text color={GRAY}>●</Text>
        : <Text dimColor>○</Text>
      const prow = (p: Proje) => {
        const l = p.last
        const devam = l?.link
          ? `▶ ${l.archived ? 'arşivden aç' : 'son oturum'} · ${age(now - l.at)}`
          : ''
        return (
          <Box key={`p:${p.name}`} flexDirection="column">
            <Box flexDirection="row" gap={1}>
              {pdot(p)}
              <Box flexGrow={1}>
                <Button key={`pname:${p.name}`} plain onPress={() => void (l?.link ? openUrl($, l.link, p.name) : openCard($, p))}>
                  {cut(p.name, width - 8)}
                </Button>
              </Box>
              <Text dimColor>{p.durumDate ? age(now - p.durumDate) : '—'}</Text>
            </Box>
            <Box flexDirection="row" gap={2} paddingLeft={2}>
              {devam && (
                <Box borderStyle="round" borderColor={l?.archived ? GRAY : GREEN} paddingX={1}>
                  <Button key={`pgo:${p.name}`} plain onPress={() => void openUrl($, l!.link!, p.name)}>{devam}</Button>
                </Box>
              )}
              <Box borderStyle="round" borderColor={PURPLE} paddingX={1}>
                <Button key={`pcard:${p.name}`} plain onPress={() => void openCard($, p)}>Kart</Button>
              </Box>
              {p.open > 0 && <Text dimColor>{`${p.open} açık oturum`}</Text>}
            </Box>
            {p.durumText !== '' && (
              <Box paddingLeft={2}>
                <Text dimColor>{cut(p.durumText, width + 4)}</Text>
              </Box>
            )}
          </Box>
        )
      }
      return (
        <Box flexDirection="column" gap={1}>
          {tabBar}
          {pj.error && <Text color={RED}>Kartlar okunamadı: {pj.error}</Text>}
          {pj.fetchedAt === 0 && !pj.error && <Text dimColor>Kartlar okunuyor…</Text>}
          {[...sections.entries()].map(([sec, list]) => {
            const key = `p:${sec}`
            const isOpen = open[key] ?? true
            return (
              <Box key={`sec:${sec}`} flexDirection="column" gap={isOpen ? 1 : 0}>
                <Button key={`ptoggle:${sec}`} plain dimColor={!isOpen} onPress={() => void update($, toggled, m => ({ ...m, [key]: !isOpen }))}>
                  {isOpen ? '▾ ' : '▸ '}{sec} <Text dimColor>{`${list.length}`}</Text>
                </Button>
                {isOpen && list.map(prow)}
              </Box>
            )
          })}
          <Box flexDirection="row" gap={2}>
            <Button key="prefresh" plain dimColor onPress={() => void refreshProjects($)}>↻ Yenile</Button>
            <Text dimColor>{pj.fetchedAt ? `güncellendi ${age(now - pj.fetchedAt)} önce` : ''}</Text>
          </Box>
          <Text dimColor>● çalışıyor  ● son 7 günde  ● açık oturum var  ○ yalnız kart/arşiv · sağdaki süre: kartın Durum tarihi</Text>
        </Box>
      )
    }

    const byGroup = new Map<string, Oturum[]>()
    for (const s of all) {
      const g = s.group ?? UNGROUPED
      byGroup.set(g, [...(byGroup.get(g) ?? []), s])
    }
    const groups = [...byGroup.entries()]
      .map(([name, list]) => ({
        name,
        list,
        running: list.filter(s => s.isRunning).length,
        done: list.filter(s => durum(s, now) === 'done').length,
        old: list.filter(s => durum(s, now) === 'old').length,
        last: Math.max(...list.map(s => s.lastActivityAt)),
      }))
      .sort((a, b) => b.running - a.running || b.done - a.done || b.last - a.last)

    const dot = (d: Durum) =>
      d === 'run' ? <Text color={GREEN}>●</Text>
      : d === 'done' ? <Text color={AMBER}>●</Text>
      : d === 'old' ? <Text dimColor>○</Text>
      : <Text color={GRAY}>●</Text>

    const row = (s: Oturum, depth: number) => {
      const d = durum(s, now)
      const indent = '  '.repeat(depth)
      const label = indent + (depth > 0 ? '└ ' : '') + cut(s.title, width - indent.length)
      return (
        <Box key={s.id} flexDirection="row" gap={1}>
          {dot(d)}
          <Box flexGrow={1}>
            {s.link ? (
              <Button key={`open:${s.id}`} plain dimColor={d === 'old'} onPress={() => void openSession($, s)}>
                {label}
              </Button>
            ) : (
              <Text dimColor={d === 'old'}>{label}</Text>
            )}
          </Box>
          <Text dimColor>{age(now - s.lastActivityAt)}</Text>
        </Box>
      )
    }

    const tree = (list: Oturum[]) => {
      const ids = new Set(list.map(s => s.id))
      const kids = new Map<string, Oturum[]>()
      const roots: Oturum[] = []
      for (const s of [...list].sort((a, b) => b.lastActivityAt - a.lastActivityAt)) {
        if (s.startedBy && ids.has(s.startedBy)) kids.set(s.startedBy, [...(kids.get(s.startedBy) ?? []), s])
        else roots.push(s)
      }
      const out: ReturnType<typeof row>[] = []
      const walk = (s: Oturum, depth: number) => {
        out.push(row(s, depth))
        for (const k of kids.get(s.id) ?? []) walk(k, depth + 1)
      }
      roots.forEach(r => walk(r, 0))
      return out
    }

    return (
      <Box flexDirection="column" gap={1}>
        {tabBar}
        <Box flexDirection="row" gap={2}>
          <Box backgroundColor={GREEN} paddingX={1}>
            <Button key="pane:run" plain onPress={() => void update($, filter, () => 'run')}>{`${counts.run} çalışıyor`}</Button>
          </Box>
          <Box backgroundColor={AMBER} paddingX={1}>
            <Button key="pane:done" plain onPress={() => void update($, filter, () => 'done')}>{`${counts.done} yeni bitti`}</Button>
          </Box>
          <Box backgroundColor={counts.ungrouped > 0 ? BLUE : GRAY} paddingX={1}>
            <Button key="pane:ungrouped" plain onPress={() => void update($, filter, () => 'ungrouped')}>{`${counts.ungrouped} grupsuz`}</Button>
          </Box>
        </Box>
        {snap.error && <Text color={RED}>Liste alınamadı: {snap.error}</Text>}
        {snap.fetchedAt === 0 && !snap.error && <Text dimColor>Oturumlar yükleniyor…</Text>}
        {f !== 'all' && (
          <Box flexDirection="column">
            <Box flexDirection="row" gap={2}>
              <Text bold>{FILTER_TITLE[f]}</Text>
              <Button key="pane:all" plain dimColor onPress={() => void update($, filter, () => 'all')}>
                ← Tümünü göster
              </Button>
            </Box>
            {(() => {
              const list = all
                .filter(s => (f === 'ungrouped' ? s.group === null : durum(s, now) === f))
                .sort((a, b) => b.lastActivityAt - a.lastActivityAt)
              return list.length === 0
                ? <Text dimColor>Şu an bu türde oturum yok.</Text>
                : list.map(s => row(s, 0))
            })()}
          </Box>
        )}
        {f === 'all' && groups.map(g => {
          const defaultOpen = g.running > 0 || g.done > 0 || g.name === UNGROUPED || now - g.last < COLLAPSE_MS
          const isOpen = open[g.name] ?? defaultOpen
          const tags = [
            `${g.list.length}`,
            g.running ? `${g.running} canlı` : '',
            g.done ? `${g.done} yeni bitti` : '',
            g.old ? `${g.old} eski` : '',
          ].filter(Boolean).join(' · ')
          return (
            <Box key={`g:${g.name}`} flexDirection="column">
              <Button
                key={`toggle:${g.name}`}
                plain
                dimColor={!isOpen}
                onPress={() => void update($, toggled, m => ({ ...m, [g.name]: !isOpen }))}
              >
                {isOpen ? '▾ ' : '▸ '}{g.name} <Text dimColor>{tags}</Text>
              </Button>
              {isOpen && tree(g.list)}
            </Box>
          )
        })}
        <Box flexDirection="row" gap={2}>
          <Button key="refresh" plain dimColor onPress={() => void refresh($)}>↻ Yenile</Button>
          <Text dimColor>
            {snap.fetchedAt ? `güncellendi ${age(now - snap.fetchedAt)} önce` : ''}
          </Text>
        </Box>
        <Text dimColor>● çalışıyor  ● 30 dk içinde bitti  ● boşta  ○ 7+ gün</Text>
      </Box>
    )
  })
}
