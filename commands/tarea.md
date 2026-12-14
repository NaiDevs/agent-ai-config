---
description: Arranca o cierra el trabajo de una tarea de Yalo Trackeo — timer, contexto previo de Engram y comentario de cierre con lo hecho. Una sesión por tarea.
---

# tarea

Ata la sesión a una tarea de Yalo Trackeo: al abrir arranca el timer y trae el contexto; al cerrar comenta lo hecho, detiene el timer y guarda el resumen en Engram. Así las horas se registran solas y cada tarea vive en su propia sesión (las sesiones largas repagan todo el historial en cada turno).

## Uso

```
/tarea YACO-704                 → abrir: timer + contexto
/tarea YACO-704 revisar cierre  → abrir con nota para el timer
/tarea fin                      → cerrar: comentario + detener timer + resumen
/tarea                          → ver timer activo y horas de hoy
```

## Comportamiento

### Elegir el MCP
- Por defecto `yalo-trackeo` (workspace Yalo Tech).
- Si `get_tarea` no encuentra el ID, probar `yalo-trackeo-emsula` (workspace EMSULA).
- No usar `seleccionar_workspace`: cambia el workspace activo para todas las sesiones.

### Abrir — `/tarea <ID> [nota]`
1. `get_tarea` con el ID. Si no existe en ningún MCP, avisar y terminar.
2. `timer_start` con `tarea_id` y la nota (si no hay nota, usar el título de la tarea). Si había otro timer corriendo, el MCP lo detiene solo: avisarlo.
3. `mem_search` con el ID (y, si no hay resultados, con 2-3 palabras clave del título) para traer trabajo previo.
4. Si la tarea está en `todo` o `backlog`, pasarla a `progreso` con `actualizar_tarea`.
5. Mostrar en pocas líneas:
   - `<ID> — <título>` · estado · prioridad · link `https://trackeo.yalo.tech/task/<ID>`
   - Lo esencial de la descripción (máx 5 líneas, no pegarla entera)
   - Lo que Engram ya sabe de la tarea (decisiones, archivos, pendientes)
   - Repo probable si la tarea o la memoria lo nombran (alias del registry)
6. Escribir `~/.claude/tarea-activa.json` con `{"id","mcp","inicio","repo"}`: `inicio` en ISO UTC (`2026-12-13T18:30:00Z`) y `repo` como **ruta absoluta de la raíz del repo** (la de `git rev-parse --show-toplevel` en la carpeta actual, o la del registry si la tarea nombra otro repo). La status line lo lee para mostrar `⏱ ID tiempo`; compara `repo` con la carpeta de cada ventana y atenúa la tarea en las ventanas de otros repos. El archivo es uno solo porque el timer de Trackeo también lo es: abrir otra tarea lo reemplaza.

### Cerrar — `/tarea fin`
1. Leer `~/.claude/tarea-activa.json`. Si no existe, usar `timer_status` para saber qué tarea tiene el timer.
2. Juntar lo hecho desde `inicio`: si hay repo conocido, `git -C <repo> log --since="<inicio>" --author=naidelyn --oneline`; sumar lo resuelto en la conversación.
3. `agregar_comentario_tarea` con un resumen corto en español:
   ```
   Avance (<fecha>):
   - <qué se hizo, 3-6 bullets>
   - Commits: <hashes cortos>
   Pendiente: <lo que queda, si aplica>
   ```
4. `timer_stop` con una nota de una línea. Mostrar la duración registrada.
5. `mem_session_summary` con lo hecho, decisiones y pendientes de la tarea (mencionar el ID para encontrarlo después).
6. Borrar `~/.claude/tarea-activa.json`.
7. No cambiar el estado de la tarea a `review`/`done` sin preguntar.

### Estado — `/tarea` sin argumentos
`timer_status` → timer activo (tarea y tiempo) y total de horas de hoy.

### Errores
- El MCP no responde → seguir sin timer y avisar "⚠️ Trackeo no disponible: el tiempo no se está registrando".
- Falla el comentario al cerrar → mostrar el texto para pegarlo a mano y detener el timer igual.
