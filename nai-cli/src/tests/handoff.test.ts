import assert from "node:assert/strict";
import test from "node:test";
import { formatearHandoff } from "../handoff.js";
import type { TurnoGuardado } from "../types.js";

function turno(proveedor: "claude" | "codex", solicitud: string, respuesta: string): TurnoGuardado {
  return { proveedor, solicitud, respuesta, fecha: "2026-12-27T00:00:00.000Z" };
}

const git = { rama: "feat/x", commitsRecientes: "abc123 Primero", cambios: " M src/a.ts" };

test("el handoff separa la tarea en curso del historial previo", () => {
  const texto = formatearHandoff(
    "demo",
    "claude",
    "codex",
    [turno("claude", "primer pedido", "listo"), turno("claude", "arregla el login", "avance")],
    git,
  );

  assert.match(texto, /Tarea en curso[^\n]*claude\):\narregla el login/);
  assert.match(texto, /Pedidos anteriores de la sesión:\n- \[claude\] primer pedido/);
  assert.match(texto, /Git: rama feat\/x/);
  assert.match(texto, /abc123 Primero/);
});

test("el resultado conserva el final de la respuesta, donde van los pendientes", () => {
  const larga = `${"x".repeat(5_000)} PENDIENTE: falta migrar`;
  const texto = formatearHandoff("demo", "claude", "codex", [turno("claude", "pedido", larga)], git);

  assert.match(texto, /…x+ PENDIENTE: falta migrar/);
  assert.ok(!texto.includes("x".repeat(2_100)));
});

test("sin turnos ni git igual produce un handoff válido", () => {
  const texto = formatearHandoff("demo", "codex", "claude", [], undefined);

  assert.match(texto, /Proyecto: demo/);
  assert.match(texto, /Estado git no disponible/);
  assert.ok(!texto.includes("Tarea en curso"));
});

test("el historial previo se limita y cada pedido ocupa una línea", () => {
  const turnos = Array.from({ length: 12 }, (_, i) => turno("claude", `pedido ${i}\ncon salto`, "ok"));
  const texto = formatearHandoff("demo", "claude", "codex", turnos, git);
  const lineas = texto.split("\n").filter((linea) => linea.startsWith("- [claude]"));

  assert.equal(lineas.length, 6);
  assert.ok(lineas.every((linea) => !linea.includes("\n")));
  assert.match(lineas.at(-1) ?? "", /pedido 10 con salto/);
});
