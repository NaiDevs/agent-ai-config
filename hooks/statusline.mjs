// Status line: modelo, % de contexto, límites de 5 h y 7 d, tarea con timer y rama de git.
// El % de contexto avisa cuándo conviene cortar la sesión: cada turno vuelve a pagar todo el historial.
import { execFileSync } from 'node:child_process'
import { readFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { basename, join, resolve } from 'node:path'

const ARCHIVO_TAREA = process.env.NAI_TAREA_FILE ?? join(homedir(), '.claude', 'tarea-activa.json')
const TAREA_VENCE_HORAS = 12
const GIT_TIMEOUT_MS = 500

const VERDE = '\x1b[32m', AMARILLO = '\x1b[33m', ROJO = '\x1b[31m', CIAN = '\x1b[36m', GRIS = '\x1b[90m', RESET = '\x1b[0m'
const color = (pct, ok, alerta) => (pct >= alerta ? ROJO : pct >= ok ? AMARILLO : VERDE)

function git(dir, ...args) {
  try {
    return execFileSync('git', ['-C', dir, ...args], {
      encoding: 'utf8', timeout: GIT_TIMEOUT_MS, windowsHide: true, stdio: ['ignore', 'pipe', 'ignore'],
    }).trim()
  } catch {
    return null
  }
}

const normalizar = (ruta) => resolve(ruta).replace(/\\/g, '/').replace(/\/$/, '').toLowerCase()

function duracion(desdeIso) {
  const min = Math.floor((Date.now() - new Date(desdeIso).getTime()) / 60000)
  if (!Number.isFinite(min) || min < 0) return null
  return min >= 60 ? `${Math.floor(min / 60)}h${String(min % 60).padStart(2, '0')}` : `${min}m`
}

function segmentoTarea(dir) {
  let t
  try {
    t = JSON.parse(readFileSync(ARCHIVO_TAREA, 'utf8'))
  } catch {
    return null
  }
  if (!t?.id || !t?.inicio) return null
  const tiempo = duracion(t.inicio)
  if (!tiempo || Date.now() - new Date(t.inicio).getTime() > TAREA_VENCE_HORAS * 3600000) return null

  // El timer es uno solo por usuario: en una sesión de otro repo se muestra atenuado y con el repo de origen
  const raiz = dir ? git(dir, 'rev-parse', '--show-toplevel') : null
  const mismoRepo = !t.repo || (raiz && normalizar(raiz) === normalizar(t.repo))
  return mismoRepo
    ? `${CIAN}⏱ ${t.id} ${tiempo}${RESET}`
    : `${GRIS}⏱ ${t.id} ${tiempo} (${basename(t.repo)})${RESET}`
}

function segmentoRama(dir) {
  if (!dir) return null
  const rama = git(dir, 'branch', '--show-current')
  if (rama === null) return null
  const nombre = rama || `@${git(dir, 'rev-parse', '--short', 'HEAD') ?? '?'}`
  // -uno: ignora archivos sin seguimiento para que no se cuelgue en repos grandes
  const sucio = git(dir, 'status', '--porcelain', '-uno')
  return `${GRIS}${nombre}${sucio ? '*' : ''}${RESET}`
}

let raw = ''
for await (const chunk of process.stdin) raw += chunk

try {
  const d = JSON.parse(raw)
  const dir = d.workspace?.current_dir ?? d.cwd
  const partes = [d.model?.display_name ?? 'modelo?']

  const ctx = d.context_window ?? {}
  let pct = ctx.used_percentage
  if (pct == null && ctx.total_input_tokens != null && ctx.context_window_size) {
    pct = (ctx.total_input_tokens / ctx.context_window_size) * 100
  }
  if (pct != null) {
    const k = ctx.total_input_tokens != null ? ` ${Math.round(ctx.total_input_tokens / 1000)}k` : ''
    partes.push(`${color(pct, 40, 70)}ctx ${Math.round(pct)}%${k}${RESET}`)
  }

  const cincoH = d.rate_limits?.five_hour?.used_percentage
  if (cincoH != null) partes.push(`${color(cincoH, 60, 85)}5h ${Math.round(cincoH)}%${RESET}`)

  const sieteD = d.rate_limits?.seven_day?.used_percentage
  if (sieteD != null) partes.push(`${color(sieteD, 60, 85)}7d ${Math.round(sieteD)}%${RESET}`)

  const tarea = segmentoTarea(dir)
  if (tarea) partes.push(tarea)

  const rama = segmentoRama(dir)
  if (rama) partes.push(rama)

  if (dir) partes.push(`${GRIS}${basename(dir)}${RESET}`)

  process.stdout.write(partes.join(' · '))
} catch {
  process.stdout.write('')
}
