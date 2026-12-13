---
description: Navega entre proyectos y workspaces por alias, sincroniza con remotos y genera o abre su grafo Graphify
---

# proyecto

Lee el `projects-registry.md` de la herramienta activa para resolver aliases de proyectos y workspaces: `~/.claude/projects-registry.md` en Claude Code o `~/.codex/projects-registry.md` en Codex. Gestiona navegación, sincronización y grafos locales de los repositorios.

## Consumo de tokens

- Las operaciones git (status, log, fetch, pull) se corren **directo, en una sola llamada**. Nunca en subagentes: cada subagente arranca con ~55k tokens de contexto base, y un `git status` directo cuesta menos de 1k.
- Para resolver un alias, buscar su fila en el registry con Grep; no leer el archivo completo.
- **Opus**: nunca sin consultar al usuario primero

## Uso

```
/proyecto [alias]          → Activa un proyecto específico
/proyecto ws [workspace]   → Activa un workspace (múltiples repos)
/proyecto list             → Lista todos los proyectos por cliente
/proyecto list [cliente]   → Solo los proyectos de ese cliente
/proyecto ws list          → Lista todos los workspaces definidos
/proyecto sync [alias]     → git pull directo sin confirmar
/proyecto github [alias]   → Muestra commits remotos pendientes
/proyecto grafo [alias]    → Genera o actualiza el grafo y abre el visor HTML
/proyecto grafo abrir [alias] → Abre el grafo existente sin regenerarlo
/proyecto grafo consulta [alias] -- [pregunta] → Consulta el grafo del proyecto
```

## Instrucciones de comportamiento

### Lenguaje natural primero

La usuaria no necesita recordar ni escribir el slash command. Detectar su intención por la forma natural en que habla y ejecutar la acción directamente. Aceptar `grafo`, `grapho`, `graph` y `graphify`, con o sin tildes y sin importar mayúsculas.

Reconocer, entre otras, estas formas:

```text
"mostrame el grafo de yalo console"       → generar/actualizar y abrir
"quiero ver el grapho de yalo console"    → generar/actualizar y abrir
"abrime el grafo de yalo console"         → abrir; si no existe, generar y abrir
"actualizame el grafo de yalo console"    → actualización incremental
"preguntale al grafo de yalo console cómo funciona auth" → consultar
"cómo se conecta AuthService con UserRepository en yalo console" → consultar o buscar path
```

Extraer el alias comparando contra el registry y elegir la coincidencia completa más larga; por ejemplo, `yalo console api` tiene prioridad sobre `yalo console`. Si la intención y el alias son claros, actuar sin pedir que la usuaria reformule ni mostrarle el comando equivalente.

### Al invocar `/proyecto [alias]`

1. Buscar la fila del alias en `~/.claude/projects-registry.md` con Grep (case-insensitive) y el encabezado `## CLIENTE | base_path` de su sección
2. Construir el path completo: `<base_path_del_cliente>\<carpeta>`
3. En **una sola llamada** Bash: `cd "<path>"` y luego
   - `git branch --show-current`
   - `git status --short | head -15`
   - `git log --oneline -5 --format="%h %ad %an: %s" --date=short`
   - `git log HEAD..@{u} --oneline 2>/dev/null` (commits remotos pendientes)
4. Mostrar resumen: alias, path, stack + esa salida
5. Si hay commits remotos: preguntar "¿Hacemos git pull?"

### Al invocar `/proyecto ws [workspace]`

1. Leer sección Workspaces de `~/.claude/projects-registry.md`
2. Resolver cada alias a su path completo
3. En **una sola llamada** Bash, recorrer los repos con un loop que imprima por cada uno:
   - Branch + último commit + `git rev-list --count HEAD..@{u}` (commits detrás del remoto)
4. Mostrar tabla de status unificado:

```
┌─ workspace: yalo bo ───────────────────────────────┐
│ yalo bo     │ ..\YALO\YaloPOSBackoffice            │
│             │ ✓ Al día  (branch: main)              │
├─────────────┼──────────────────────────────────────┤
│ yalo bo api │ ..\YALO\YaloPOSBackofficeAPI         │
│             │ ↓ 2 commits por bajar  (branch: dev)  │
│             │ Último: "fix: endpoint facturas" 3h   │
└─────────────┴──────────────────────────────────────┘
```

5. Si hay repos con commits pendientes: preguntar "¿Hacer git pull? (todos/algunos/no)"

### Con workspace activo

Cuando el usuario pregunta "¿qué cambió hoy?" o "¿hay algo sin mergear?":
- Una sola llamada Bash con un loop sobre los repos del workspace (`git log --since=midnight`, `git status --short`, `git log @{u}..HEAD`)
- Devolver solo lo relevante: no cargar diffs

### Al mencionar un alias sin invocar el skill

Si el usuario menciona un alias en conversación:
1. Reconocerlo desde el registry activo, no solo desde memoria.
2. Si expresó una acción clara, ejecutarla directamente.
3. Si solo mencionó el proyecto sin pedir una acción, informar path y stack y ofrecer activarlo.

### Paths base por cliente

```
YALO:          C:\Users\naide\OneDrive\Documentos\Proyectos\YALO\
LA BODEGA:     C:\Users\naide\OneDrive\Documentos\Proyectos\LA BODEGA\
CORINSA BI:    C:\Users\naide\OneDrive\Documentos\Proyectos\CORINSA BI\
CORINSA CPA:   C:\Users\naide\OneDrive\Documentos\Proyectos\CORINSA CPA\
ULTIMATE LABS: C:\Users\naide\OneDrive\Documentos\Proyectos\ULTIMATE LABS\
EMSULA DOCTOR: C:\Users\naide\OneDrive\Documentos\Proyectos\EMSULA DOCTOR\
NAI:           C:\Users\naide\OneDrive\Documentos\Proyectos\Nai\
```

### `/proyecto list` y `/proyecto list [cliente]`

Mostrar tabla compacta agrupada por cliente con alias, stack y descripción.
Filtrar por cliente si se especifica (ej. `/proyecto list yalo`, `/proyecto list bodega`).

### `/proyecto sync [alias]`

`git pull` directo sin preguntar.

### `/proyecto github [alias]`

- `git fetch` + `git log HEAD..origin/<branch> --oneline` directo
- Mostrar commits remotos pendientes y rama actual vs remota

### `/proyecto grafo [alias]`

1. Resolver el alias exacto, case-insensitive, desde el registry activo.
2. Construir y validar el path completo `<base_path_del_cliente>\<carpeta>`.
3. Activar la skill oficial `graphify` sobre ese path:
   - Si no existe `graphify-out/graph.json`, generar el grafo completo.
   - Si ya existe, ejecutar la actualización incremental.
4. Abrir `<path>/graphify-out/graph.html` con el navegador predeterminado.
5. Mostrar el alias, path del repositorio y path del visor generado.

Cada repositorio conserva su propio `graphify-out/`. No combinar grafos de un workspace ni guardarlos en `agent-ai-config`.

### `/proyecto grafo abrir [alias]`

1. Resolver el alias desde el registry activo.
2. Abrir `<path>/graphify-out/graph.html` sin actualizar el índice.
3. Si no existe, indicar que primero se ejecute `/proyecto grafo [alias]`.

En Windows usar `Start-Process`; en macOS `open`; en Linux `xdg-open`.

### `/proyecto grafo consulta [alias] -- [pregunta]`

1. Resolver el alias desde el registry activo y trabajar desde su path.
2. Verificar que exista `graphify-out/graph.json`.
3. Ejecutar `graphify query "<pregunta>"` y devolver una respuesta breve con los archivos relacionados.
4. Si no hay grafo, generarlo antes mediante la skill oficial `graphify`.

Ejemplos:

```text
/proyecto grafo "yalo console"
/proyecto grafo abrir "yalo console"
/proyecto grafo consulta "yalo console" -- "cómo fluye la autenticación"

mostrame el grafo de yalo console
abrime el grapho de yalo console
preguntale al grafo de yalo console cómo fluye la autenticación
```
