// Status line: modelo, % de contexto usado y uso del límite de 5 h.
// El % de contexto avisa cuándo conviene cortar la sesión: cada turno vuelve a pagar todo el historial.
import { basename } from 'node:path'

let raw = ''
for await (const chunk of process.stdin) raw += chunk

const VERDE = '\x1b[32m', AMARILLO = '\x1b[33m', ROJO = '\x1b[31m', GRIS = '\x1b[90m', RESET = '\x1b[0m'
const color = (pct, ok, alerta) => (pct >= alerta ? ROJO : pct >= ok ? AMARILLO : VERDE)

try {
  const d = JSON.parse(raw)
  const partes = []

  partes.push(d.model?.display_name ?? 'modelo?')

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

  const dir = d.workspace?.current_dir ?? d.cwd
  if (dir) partes.push(`${GRIS}${basename(dir)}${RESET}`)

  process.stdout.write(partes.join(' · '))
} catch {
  process.stdout.write('')
}
