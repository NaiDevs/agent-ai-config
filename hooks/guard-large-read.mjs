// Hook PreToolUse: bloquea leer completo un archivo grande.
// Leer de punta a punta archivos como FacturasController.cs (160kB) o YaloCobroEntities.cs (1.1MB)
// mete decenas de miles de tokens que se vuelven a pagar en cada turno siguiente de la sesión.
// Claude Code lee con la tool Read (file_path/limit); Codex lee por shell (cat, type, Get-Content),
// así que el mismo script atiende ambos formatos de tool_input.
import { statSync } from 'node:fs'
import { extname, resolve } from 'node:path'

const LIMITE_BYTES = 40_000
const MAX_LINEAS = 400
// Imágenes, PDFs y notebooks los procesa Read aparte; su tamaño en disco no refleja tokens
const EXCLUIDAS = new Set(['.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.pdf', '.ipynb'])
const LECTORES = new Set(['cat', 'type', 'more', 'gc', 'get-content'])
const FLAGS_CON_VALOR = new Set(['-encoding', '-path', '-literalpath'])

function rutaDesdeComando(comando) {
  let texto = Array.isArray(comando) ? comando[comando.length - 1] : comando
  if (typeof texto !== 'string') return null
  // Codex en Windows suele envolver el comando en powershell -Command "..."
  const envuelto = texto.match(/^\s*(?:(?:powershell|pwsh)(?:\.exe)?(?:\s+-\w+)*?\s+-c(?:ommand)?|bash(?:\.exe)?\s+-l?c|cmd(?:\.exe)?\s+\/c)\s+(.+)$/i)
  if (envuelto) texto = envuelto[1].trim().replace(/^"(.*)"$|^'(.*)'$/s, '$1$2')
  // Con tuberías, encadenados o redirecciones la salida ya se recorta o no va al contexto
  if (/[|;&<>]/.test(texto)) return null

  const tokens = texto.trim().match(/"[^"]*"|'[^']*'|\S+/g) ?? []
  if (!LECTORES.has((tokens[0] ?? '').toLowerCase())) return null

  const rutas = []
  for (let i = 1; i < tokens.length; i++) {
    const t = tokens[i].toLowerCase()
    if (/^-(totalcount|head|tail|first|last|n)$/.test(t)) return null
    if (FLAGS_CON_VALOR.has(t)) {
      if (t !== '-encoding') rutas.push(tokens[++i])
      else i++
      continue
    }
    if (t.startsWith('-')) continue
    rutas.push(tokens[i])
  }
  if (rutas.length !== 1 || !rutas[0]) return null
  return rutas[0].replace(/^["']|["']$/g, '')
}

let raw = ''
for await (const chunk of process.stdin) raw += chunk

try {
  const { tool_input: input = {}, cwd } = JSON.parse(raw)
  let ruta = input.file_path
  if (ruta) {
    if (input.limit && input.limit <= MAX_LINEAS) process.exit(0)
  } else {
    ruta = rutaDesdeComando(input.command)
    if (!ruta) process.exit(0)
    ruta = resolve(cwd ?? process.cwd(), ruta)
  }
  if (EXCLUIDAS.has(extname(ruta).toLowerCase())) process.exit(0)

  const bytes = statSync(ruta).size
  if (bytes <= LIMITE_BYTES) process.exit(0)

  const kb = Math.round(bytes / 1024)
  const tokens = Math.round(bytes / 4000)
  const alternativa = input.file_path
    ? `Ubicá lo necesario con Grep (-n) y leé ese tramo con offset y limit <= ${MAX_LINEAS}.`
    : `Ubicá lo necesario con rg -n y leé solo ese tramo (sed -n 'A,Bp' o Get-Content | Select-Object -Skip A -First ${MAX_LINEAS}).`
  process.stderr.write(`Archivo de ${kb}kB (~${tokens}k tokens): no se lee completo. ${alternativa}`)
  process.exit(2)
} catch {
  // Ante cualquier fallo del hook, no bloquear el trabajo
  process.exit(0)
}
