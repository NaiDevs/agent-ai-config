// Hook PreToolUse(Read): bloquea leer completo un archivo grande.
// Leer de punta a punta archivos como FacturasController.cs (160kB) o YaloCobroEntities.cs (1.1MB)
// mete decenas de miles de tokens que se vuelven a pagar en cada turno siguiente de la sesión.
import { statSync } from 'node:fs'
import { extname } from 'node:path'

const LIMITE_BYTES = 40_000
const MAX_LINEAS = 400
// Imágenes, PDFs y notebooks los procesa Read aparte; su tamaño en disco no refleja tokens
const EXCLUIDAS = new Set(['.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.pdf', '.ipynb'])

let raw = ''
for await (const chunk of process.stdin) raw += chunk

try {
  const { tool_input: input = {} } = JSON.parse(raw)
  const ruta = input.file_path
  if (!ruta || EXCLUIDAS.has(extname(ruta).toLowerCase())) process.exit(0)
  if (input.limit && input.limit <= MAX_LINEAS) process.exit(0)

  const bytes = statSync(ruta).size
  if (bytes <= LIMITE_BYTES) process.exit(0)

  const kb = Math.round(bytes / 1024)
  const tokens = Math.round(bytes / 4000)
  process.stderr.write(
    `Archivo de ${kb}kB (~${tokens}k tokens): no se lee completo. ` +
    `Ubicá lo necesario con Grep (-n) y leé ese tramo con offset y limit <= ${MAX_LINEAS}.`
  )
  process.exit(2)
} catch {
  // Ante cualquier fallo del hook, no bloquear el trabajo
  process.exit(0)
}
