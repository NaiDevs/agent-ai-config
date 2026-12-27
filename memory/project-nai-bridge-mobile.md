---
name: project-nai-bridge-mobile
description: "DESCARTADOS 2026-12-27: nai-bridge (servidor Node) y nai-mobile (app Flutter de chat); borrados del repo agent-ai-config, respaldo en zip"
metadata:
  node_type: memory
  type: project
  originSessionId: 962bfd4f-4133-4792-9d2f-d02d5396a7e2
  modified: 2026-12-27T23:34:18.301Z
---

**nai-bridge** (TLS/QR/chat/Yalo Brain vía MCP) y **nai-mobile** (Flutter + SQLCipher) se borraron de `agent-ai-config` el 2026-12-27. Siguen vivos `nai-cli/` ([[decision-nai-cli]]) y `packages/nai-sync-protocol/` (huérfano, nadie lo usa).

**Why:** el chat móvil era texto puro sin herramientas, con la PC encendida y en la misma red; la app de Claude (conector personalizado con el MCP remoto del Brain) y Remote Control cubren lo mismo con mucho menos mantenimiento. El diferencial real de Nai es el CLI que alterna Claude/Codex con handoff.

**How to apply:** no proponer retomar el chat móvil ni el bridge sin una razón nueva (p. ej. memoria Engram offline en el teléfono). Respaldo: `C:\Users\naide\OneDrive\Documentos\Proyectos\Nai\respaldo-nai-bridge-mobile-2026-12-27.zip` (sin node_modules/build); lo ya commiteado sigue en el historial de git. Aprendizaje reutilizable: `claude --safe-mode` desactiva todo MCP aunque se pase --mcp-config; `--bare` rompe el login; `--setting-sources project` desde un cwd temporal conecta MCP sin hooks del usuario. El MCP de consulta del Brain (`yalo-brain/yalo-os/brain-mcp`) sigue disponible por su cuenta.
