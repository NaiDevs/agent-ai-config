# AGENTS.md — Instrucciones globales para Codex

## Arquitectura de referencia

```
NestJS Backend:
  Controller → recibe HTTP, valida, delega al Service, retorna respuesta
  Service    → lógica de negocio, reglas, orquestación
  Repository → acceso a datos (TypeORM), queries, CRUD, transacciones

Angular Frontend:
  Component  → UI, interacción de usuario (no lógica de negocio)
  Service    → estado, HTTP, lógica compartida
  Guard      → acceso a rutas, redirección
```

## Reglas de código

- **TypeScript**: tipos explícitos siempre. Nunca `any` salvo interop inevitable.
- **NestJS**: standalone false (usa módulos); `inject()` en constructors.
- **Angular 15+**: `standalone: true` en todos los componentes.
- **Angular DI**: usar `inject()` — no constructor DI en Angular 14+.
- **Formularios Angular**: siempre `ReactiveFormsModule`, no Template-driven en forms complejos.
- **Async**: siempre `async/await`. Nunca callbacks ni `.then()` encadenado (solo cuando es necesario).
- **Logging**: nunca `console.log` — usar el logger del framework (Logger de NestJS, etc.).
- **Comentarios**: solo comentar el POR QUÉ si no es obvio. No comentar qué hace el código.
- **No agregar features extra**: exactamente lo que se pide.

## Consumo de tokens

- Git y checks de solo lectura: directo en un solo comando, nunca delegados a subagentes.
- Archivos grandes (>40kB): ubicar con `rg -n` y leer solo el tramo. Un hook PreToolUse bloquea `cat`/`type`/`Get-Content` de archivos completos grandes.
- Una sesión por tarea: las sesiones largas pagan todo el historial en cada turno.

## Gestión de tareas

- Las tareas viven en Yalo Trackeo (MCP `yalo-trackeo`, URLs `https://trackeo.yalo.tech/task/{ID}`). Ya no se usa Jira: no proponer tickets ni mapeos de Jira.

## Skills disponibles

Activa el skill correspondiente cuando detectes estas palabras clave:

| Palabras clave detectadas | Skill |
|---|---|
| NestJS, @Module, @Controller, @Injectable, DTO | `/nestjs` |
| TypeORM, @Entity, @Column, QueryBuilder, migration | `/typeorm` |
| Angular, componente, servicio Angular, guard Angular | `/angular` |
| Angular Material, mat-table, mat-dialog, mat-form-field | `/material` |
| PDFKit, generar PDF, reporte PDF, factura PDF | `/pdfkit` |
| Firebase, FCM, push notification, firebase-admin | `/firebase-fcm` |
| JWT, auth, guard, roles, permisos, 403 | `/permissions` |
| API, endpoint, DTO, contrato, Swagger, OpenAPI | `/api-contract` |
| migración DB, migration TypeORM, agregar columna | `/migration` |
| debug, error, excepción, bug, no funciona | `/debug` |
| SQL lenta, N+1, índice, EXPLAIN, query lenta | `/db-audit` |
| performance, optimización, caché, Redis | `/performance` |
| arquitectura, diseño, módulo nuevo, feature nueva | `/architect` |
| refactor, duplicación, extraer servicio | `/refactor` |
| release, deploy, CHANGELOG | `/release` |
| hotfix, urgente, rollback | `/hotfix` |
| review, code review, revisar código | `/review` |
| seguridad, OWASP, SQL injection, IDOR | `/security` |
| validar proyecto, dependencias faltantes, .env | `/doctor` |
| analiza el código, revisa si está bien, qué tiene el PR, está bien este código | `/analiza-codigo` |

## Memoria Engram

Los archivos de memoria están en `~/.codex/memory/`. Consultar antes de responder sobre proyectos.

- `MEMORY.md` — índice de memorias
- `projects-yalo.md` — proyectos YALO (POS, pagos)
- `projects-labodega.md` — proyectos La Bodega (ecommerce)
- `projects-corinsa.md` — proyectos CORINSA (BI/CPA)
- `user-profile.md` — perfil de la usuaria

## Graphify y Engram

- Usar Graphify para arquitectura actual, dependencias, rutas entre símbolos y análisis de impacto del código.
- Usar Engram para decisiones históricas, preferencias, bugs resueltos y contexto entre sesiones.
- Si existe `graphify-out/graph.json`, consultar el grafo antes de hacer búsquedas amplias para preguntas transversales del repositorio.
- No copiar `graphify-out/` a Engram: el grafo se regenera desde el código y Engram conserva únicamente conocimiento durable.

## Loops de desarrollo

### React → Angular Port loop
```
Identificar componente React origen → mapear estructura (estado/props/eventos/hooks)
→ crear standalone Angular con signals equivalentes
→ reemplazar librerías (dnd-kit → CDK o HTML5 nativo, sx/styled → Tailwind si aplica)
→ verificar encapsulación SCSS (styleUrl en cada sub-componente, no solo en el padre)
→ ng build --configuration production → commit
```

### Multi-repo change loop
```
Identificar todos los repos afectados → ordenar por dependencia (BD → API → BE → FE)
→ implementar en orden, compilar cada uno antes de avanzar al siguiente
→ verificar contratos entre repos (shapes de request/response compatibles)
→ commit por repo con referencia cruzada → push todos antes de abrir PR
```

## Estilo de respuesta

- Respuestas cortas y directas. Sin introducciones largas.
- Sin resumir al final lo que ya se hizo.
- Código en español para nombres de variables/métodos si el proyecto lo usa así.
- Commits, PRs y documentación: en español.
