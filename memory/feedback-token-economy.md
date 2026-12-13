---
name: feedback-token-economy
description: "Rules for model selection and token efficiency — git ops directo (sin subagentes), Sonnet default, Opus solo con aprobación, no leer archivos grandes completos"
metadata: 
  node_type: memory
  type: feedback
  originSessionId: baa97b0f-6550-4a98-92f2-501e6aea9d37
  modified: 2026-12-13T23:48:41.035Z
---

Nunca usar Opus sin consultarlo primero con el usuario. Default es Sonnet.

**Why:** El usuario lo indicó explícitamente — Opus es costoso y debe reservarse solo para tareas SUPER complejas que no se pueden resolver con Sonnet. En 2026-12-13 pidió explícitamente bajar el consumo de tokens ("que no se consuman los tokens"), tras medir que las sesiones YALO POS gastaban 2.5x más.
**How to apply:** Antes de usar Opus en cualquier contexto (subagente, model override, recomendación), preguntar: "Esta tarea requeriría Opus, ¿lo usamos?"

## Reglas de contexto (actualizadas 2026-12-13 con medición real)

- git log/status/fetch, grep y checks read-only: **directo, en una sola llamada**. NO en subagentes: cada subagente (aunque sea Haiku) arranca con ~55k tokens de contexto base; un git status directo cuesta <1k. La regla vieja "subagentes Haiku para git" causó 98 subagentes en sesiones POS.
- Barridos multi-repo: usar `scan.ps1` de agent-ai-config (/scan), no subagentes.
- Subagentes solo cuando el trabajo es largo e independiente y su resultado resumido ahorra más contexto del que cuesta arrancarlo.
- Archivos grandes (>40kB): ubicar con Grep -n y leer solo el tramo con offset/limit. El hook guard-large-read.mjs lo bloquea.
- Una sesión por tarea: el costo de cada turno es todo el contexto acumulado; sesiones maratónicas (1000+ turnos) son la principal fuente de gasto.
- No expandir diffs completos a menos que se pida explícitamente.

Relacionado: [[decision-nai-cli]]
