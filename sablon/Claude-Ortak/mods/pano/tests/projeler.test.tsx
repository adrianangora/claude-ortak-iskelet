import { expect, test } from 'claude-code/testing'

const SESSIONS = JSON.stringify([
  { sessionId: 'local_a', title: 'Ornek yonetici', cwd: '/Users/x/Documents/Ornek', isRunning: true,
    lastActivityAt: new Date().toISOString(), group: { name: 'Ornek' }, link: 'claude://a' },
  { sessionId: 'local_b', title: 'ornek-site tanıtım filmi', cwd: '/Users/x/code/ornek-site', isArchived: true,
    lastActivityAt: new Date(Date.now() - 9 * 864e5).toISOString(), group: null, link: 'claude://b' },
])
const INDEX = '# Projeler\n### Web\n- [[Ornek Uygulama]] — örnek uygulama\n- [[Web sitesi tanıtım filmleri]]\n## Kart şablonu\n'
const CARD: Record<string, string> = {
  'Ornek Uygulama': '# Ornek Uygulama\n- **Yol:** `~/Documents/Ornek Uygulama`\n- **Durum:** 23.11.2026 — ilk sürüm\n',
  'Web sitesi tanıtım filmleri': '# T\n- **Yol:** `Bulut/Videolar/tanıtım/`\n- **Oturum anahtarı:** tanıtım\n- **Durum:** 09.11.2026 — filmler\n',
}

function engine(on: any) {
  on('command.register', () => ({ value: { command: 'pano' } }))
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('session.start', (_: unknown, e: any) => ({ cwd: e.cwd }))
  on('clock.every', () => ({ value: undefined }))
  on('mcp.call', () => ({ value: { content: [{ type: 'text', text: SESSIONS }], isError: false } }))
  on('fs.read', (_: unknown, e: any) => {
    const p: string = e.path
    if (p.endsWith('/Projeler.md')) return { value: INDEX }
    const name = decodeURIComponent(p.split('/projeler/')[1] ?? '').replace(/\.md$/, '')
    return CARD[name] !== undefined ? { value: CARD[name] } : { error: { message: 'ENOENT' } }
  })
}

test('şeritte Projeler düğmesi ve panelde proje listesi', async ($, on) => {
  engine(on)
  await $.session.start({ cwd: '/', surface: 'desktop', isInteractive: true })
  await new Promise(r => setTimeout(r, 50))
  const band = await $.ui.mount({
    plugin: 'pano', component: 'AbovePrompt', surface: 'desktop',
    props: { hasSurvey: false, isCollapsed: false, isWorking: false, maxRows: 10, bodyColumns: 100, scroll: { offset: 0, bodyRows: 10 } },
  } as any)
  const btn = await band.find({ type: 'Button', key: 'band:projects' })
  expect(btn).toBeTruthy()
  await band.unmount()

  const pane = await $.ui.mount({
    plugin: 'pano', component: 'Pane', requestId: 'pano', surface: 'desktop',
    props: { title: 'Pano', isFocused: true, bodyColumns: 60, placement: 'dock', scroll: { offset: 0, bodyRows: 40 }, view: {} },
  } as any)
  await pane.press({ key: 'tab:proje' })
  await new Promise(r => setTimeout(r, 50))
  expect(await pane.find({ type: 'Button', key: 'pcard:Ornek Uygulama' })).toBeTruthy()
  const go = await pane.find({ type: 'Button', key: 'pgo:Web sitesi tanıtım filmleri' })
  expect(go).toBeTruthy()
  await pane.unmount()
})
