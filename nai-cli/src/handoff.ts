import type { EstadoProyecto, Proveedor, TurnoGuardado } from "./types.js";
import { ejecutarPrograma } from "./providers/process.js";

export interface EstadoGit {
  rama: string;
  commitsRecientes: string;
  cambios: string;
}

const MAXIMO_TAREA = 2_000;
const MAXIMO_RESULTADO = 2_000;
const MAXIMO_HISTORIAL = 160;
const TURNOS_HISTORIAL = 6;

async function git(ruta: string, argumentos: readonly string[]): Promise<string> {
  const resultado = await ejecutarPrograma("git", [...argumentos], ruta);
  return resultado.stdout.trim();
}

async function obtenerEstadoGit(ruta: string): Promise<EstadoGit | undefined> {
  try {
    const [rama, commitsRecientes, estado, diff] = await Promise.all([
      git(ruta, ["rev-parse", "--abbrev-ref", "HEAD"]),
      git(ruta, ["log", "-3", "--oneline"]),
      git(ruta, ["status", "--short"]),
      git(ruta, ["diff", "--stat"]),
    ]);
    return { rama, commitsRecientes, cambios: [estado, diff].filter(Boolean).join("\n") };
  } catch {
    return undefined;
  }
}

function recortarInicio(texto: string, maximo: number): string {
  return texto.length <= maximo ? texto : `${texto.slice(0, maximo)}…`;
}

// Las conclusiones y pendientes de una respuesta van al final, no al principio.
function recortarFinal(texto: string, maximo: number): string {
  return texto.length <= maximo ? texto : `…${texto.slice(-maximo)}`;
}

function unaLinea(texto: string): string {
  return recortarInicio(texto.replace(/\s+/g, " ").trim(), MAXIMO_HISTORIAL);
}

export function formatearHandoff(
  alias: string,
  origen: Proveedor,
  destino: Proveedor,
  turnos: readonly TurnoGuardado[],
  estadoGit: EstadoGit | undefined,
): string {
  const ultimo = turnos.at(-1);
  const previos = turnos.slice(0, -1).slice(-TURNOS_HISTORIAL);

  const secciones: string[] = [
    "Contexto de continuidad generado por Nai.",
    `Proyecto: ${alias}\nCambio de proveedor: ${origen} -> ${destino}`,
  ];

  if (ultimo) {
    secciones.push(
      `Tarea en curso (último pedido del usuario, atendido por ${ultimo.proveedor}):\n${recortarInicio(ultimo.solicitud, MAXIMO_TAREA)}`,
      `Último resultado de ${ultimo.proveedor} (puede incluir pendientes al final):\n${recortarFinal(ultimo.respuesta, MAXIMO_RESULTADO)}`,
    );
  }

  if (previos.length > 0) {
    const lineas = previos.map((turno) => `- [${turno.proveedor}] ${unaLinea(turno.solicitud)}`);
    secciones.push(`Pedidos anteriores de la sesión:\n${lineas.join("\n")}`);
  }

  if (estadoGit) {
    secciones.push(
      `Git: rama ${estadoGit.rama}`,
      `Commits recientes:\n${estadoGit.commitsRecientes || "Sin commits."}`,
      `Cambios locales:\n${estadoGit.cambios || "Sin cambios locales."}`,
    );
  } else {
    secciones.push("Estado git no disponible.");
  }

  secciones.push("Continuá desde este estado. Verificá el código antes de asumir que una modificación fue aplicada.");
  return secciones.join("\n\n");
}

export async function crearHandoff(
  proyecto: EstadoProyecto,
  origen: Proveedor,
  destino: Proveedor,
): Promise<string> {
  const estadoGit = await obtenerEstadoGit(proyecto.ruta);
  return formatearHandoff(proyecto.alias, origen, destino, proyecto.turnos, estadoGit);
}
