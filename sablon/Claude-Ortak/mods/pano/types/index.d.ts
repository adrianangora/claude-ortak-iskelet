export type Oturum = {
  id: string
  title: string
  group: string | null
  isRunning: boolean
  lastActivityAt: number
  startedBy?: string
  link?: string
}

export type Suzgec = 'all' | 'run' | 'done' | 'ungrouped'

export type Sekme = 'oturum' | 'proje'

export type Anlik = {
  sessions: Oturum[]
  fetchedAt: number
  error?: string
}

/** Projenin son oturumu (arşivdekiler dahil). */
export type SonOturum = {
  title: string
  link?: string
  archived: boolean
  running: boolean
  at: number
}

/** Bilgi/Projeler.md'deki bir kart. */
export type Proje = {
  name: string
  section: string
  desc: string
  cardPath: string
  durumDate: number
  durumText: string
  open: number
  last?: SonOturum
}

export type ProjeAnlik = {
  projects: Proje[]
  fetchedAt: number
  error?: string
}

declare module 'claude-code' {
  interface PluginState {
    pano: {
      snapshot: Shaped<Anlik>
      toggled: Shaped<Record<string, boolean>>
      filter: Shaped<Suzgec>
      tab: Shaped<Sekme>
      projeler: Shaped<ProjeAnlik>
    }
  }
}
