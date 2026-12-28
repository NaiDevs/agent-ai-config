---
name: nai-cli-control-plane
description: "DESCARTADO 2026-12-27: Nai CLI (nai-cli) eliminado de agent-ai-config; ya no existe el comando global nai"
metadata:
  node_type: memory
  type: decision
---

# Nai CLI — eliminado

El CLI `nai` (alternar Claude Code/Codex con handoff, sesiones por proveedor, métricas) se borró de `agent-ai-config` el 2026-12-27, junto con `nai-bridge` y `nai-mobile` ([[project-nai-bridge-mobile]]). La usuaria no le vio sentido: `claude` y `codex` directos cubren el caso.

**Why:** tras descartar el chat móvil, el CLI quedó como lo único de Nai y no justificaba mantenerse; el uso real no estaba validado.

**How to apply:** no proponer retomar Nai ni un wrapper que alterne proveedores sin una razón nueva. Respaldo: `C:\Users\naide\OneDrive\Documentos\Proyectos\Nai\respaldo-nai-cli-2026-12-27.zip` (sin node_modules/dist); el historial git conserva todo lo commiteado. Se quitaron también `InstallNaiCli` de setup.ps1, el chequeo de doctor.ps1, la sección del README y el shim global (`nai`, `nai.cmd`). Queda en disco `~/.nai/` (state.json, devices/, uploads/): datos locales sin uso, borrar si se quiere.
