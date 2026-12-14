---
description: Standup diario a tu DM de Slack — Hecho (commits de hoy) + En progreso/Próximo (Yalo Trackeo) + horas + Blockers. Acepta alcance por proyecto.
---

# standup

Arma un standup del día y lo manda a tu propio DM de Slack. Reúne lo hecho (commits de hoy), lo que está en progreso y lo próximo (Yalo Trackeo), las horas registradas hoy, y te pregunta los blockers.

## Uso

```
/standup                     → todos los clientes
/standup yalo                → solo YALO
/standup yalo bodega corinsa → solo esos
/standup yalo preview        → arma sin enviar (dry-run)
/standup preview             → todos, sin enviar
```

## Config

```
STANDUP_DESTINO = "self-dm"   # DM propio en Slack. Cambiar solo si querés otro destino.
```

## Comportamiento

### Modelo
Sin subagentes: los commits salen de `scan.ps1` en un solo proceso y las tareas de una consulta al MCP. El agente principal ensambla y manda a Slack.

### Paso 0 — Resolver alcance
1. Parsear los argumentos. Si aparece `preview` (en cualquier posición), activar modo dry-run y quitarlo de la lista.
2. Los argumentos restantes son alias de cliente o de repo (`yalo`, `bodega`, `corinsa`, `cpa`, `bi`, `doctor`, `ult`, `nai`, o un alias de repo del registry).
3. **Sin argumentos** → todos los clientes.
4. Guardar el conjunto de **clientes** en alcance (para el Paso 1 y para elegir el workspace de Trackeo en el Paso 2).

### Paso 1 — HECHO (commits de hoy)
1. Una sola llamada:
   ```
   powershell -NoProfile -File "<repo agent-ai-config>/scan.ps1" hoy naidelyn
   ```
   Imprime solo los repos con commits de hoy de Naidelyn, agrupados por cliente, con máximo 10 commits por repo.
2. Si hubo alcance explícito, quedarse solo con los clientes/repos en alcance.
   Ignorar los commits automáticos `sync: actualiza config local` y los merges; no son trabajo para reportar.
3. Armar "Hecho" agrupado por proyecto. Si no hay commits, "Hecho" queda vacío (se omite en el ensamblado).

### Paso 2 — EN PROGRESO + PRÓXIMO + HORAS (Yalo Trackeo)
1. Workspace por cliente — sin cambiar el workspace activo (`seleccionar_workspace` afecta a todas las sesiones):
   - yalo → MCP `yalo-trackeo` (workspace Yalo Tech)
   - doctor → MCP `yalo-trackeo-emsula` (workspace EMSULA)
   - el resto (bodega, corinsa, cpa, bi, ult, nai) → sin Trackeo, se omite
2. Por cada MCP en alcance, dos llamadas a `buscar_tareas` con `asignado_id: "naidelynmaldonado"`:
   - `estado: "progreso"` y `estado: "review"` → **En progreso** (listar todas; marcar las de review con "(review)").
   - `estado: "todo"` → **Próximo** (máx 5; priorizar `urgent`/`high`).
3. Horas: `timer_status` del MCP `yalo-trackeo` → total registrado hoy y, si hay timer corriendo, en qué tarea.
4. Formato de cada tarea: `<ID> — <título>` con link `https://trackeo.yalo.tech/task/<ID>`.

### Paso 3 — BLOCKERS
Preguntar a la usuaria: "¿Algún blocker? (algo que te esté frenando: esperás respuesta/review, una dependencia no lista, falta acceso/credenciales, una decisión pendiente, un bug trabado). Enter o 'no' para omitir." Si responde vacío o "no", no se incluye la sección.

### Paso 4 — ENSAMBLAR
Obtener la hora local (ej. `date +%H` en Bash) y elegir saludo + emoji según el momento del día:
- 05:00–11:59 → `:sunny:` + "Buenos días"
- 12:00–18:59 → `:city_sunset:` + "Buenas tardes"
- 19:00–04:59 → `:crescent_moon:` + "Buenas noches"

Construir el mensaje en formato Slack mrkdwn, con tono hondureño natural. Omitir cualquier sección vacía. Plantilla:

```
<emoji> *<saludo> — Standup <fecha dd mmm yyyy>*

*Hecho hoy*
• <Cliente> — <repo>: <n> commits (<subjects resumidos>)

*En progreso*
• <<link>|<ID>> — <título>

*Próximo*
• <<link>|<ID>> — <título>

*Horas hoy*: <total> (timer en <ID> si está corriendo)

*Blockers*
• <lo que dijo la usuaria>
```

Si no hubo NADA (0 commits y 0 tareas), no ensamblar: responder "No hay nada para el standup de hoy" y terminar.

### Paso 5 — PREVIEW (opcional)
Solo si se invocó con el flag `preview`: mostrar el mensaje ensamblado en la conversación, terminar acá (NO enviar) e indicar "modo preview — no se envió".
Si NO es preview, seguir directo al envío **sin pedir confirmación**: el destino es siempre tu propio DM (privado, sin riesgo de destinatario equivocado).

### Paso 6 — ENVIAR
1. Resolver el self-DM: con el MCP Slack, identificar al usuario propio y abrir/usar el DM consigo misma (canal directo del propio usuario).
2. Enviar con `slack_send_message` al self-DM el mensaje ensamblado (mrkdwn).
3. Confirmar en la conversación "Standup enviado a tu DM".

### Manejo de errores (degradar, nunca reventar)
- Trackeo no responde → armar igual con "Hecho" y poner "⚠️ Trackeo no disponible" en vez de En progreso/Próximo/Horas.
- El barrido de un repo/cliente falla → saltarlo y anotar al pie "(no se pudo leer: <repo>)".
- El envío a Slack falla → mostrar el mensaje completo en la conversación para copiar a mano, y avisar el error. Nunca se pierde el standup.
