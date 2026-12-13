---
description: Sweeps multi-repo en paralelo — qué cambió hoy, qué hizo [autor], repos con cambios pendientes
---

# scan

Hace sweeps multi-repo con un script que recorre todo el registry en un solo proceso. Sirve para consultas del tipo "qué cambió hoy", "qué hizo [autor]" o "cuáles repos tienen cambios pendientes" — sin cargar cada repo en el contexto principal.

## Uso

```
/scan hoy              → Commits de hoy en todos los repos
/scan semana           → Commits de esta semana en todos los repos
/scan [autor]          → Commits de ese autor en todos los repos (últimos 30 días)
/scan [alias]          → Cambios recientes en un proyecto específico
/scan pendientes       → Repos con commits locales sin pushear
/scan atras            → Repos con commits remotos no bajados (requiere git fetch)
```

## Instrucciones de comportamiento

Correr **un solo comando** y mostrar su salida tal cual. No lanzar subagentes ni correr git repo por repo: el script ya recorre todo el registry y filtra.

```powershell
& "C:\Users\naide\OneDrive\Documentos\Proyectos\Nai\agent-ai-config\scan.ps1" <modo> ["valor"]
```

| Pedido | Comando |
|---|---|
| `/scan hoy` | `scan.ps1 hoy` |
| `/scan semana` | `scan.ps1 semana` |
| `/scan [autor]` | `scan.ps1 autor "nombre"` (últimos 30 días, case-insensitive) |
| `/scan [alias]` | `scan.ps1 alias "yalo bo api"` (hace fetch) |
| `/scan pendientes` | `scan.ps1 pendientes` |
| `/scan atras` | `scan.ps1 atras` (hace fetch en paralelo) |

Si el usuario pide un resumen, resumir a partir de esa salida; no volver a consultar los repos.

### Formato del reporte

```
=== /scan hoy — 13 jun 2026 ===

YALO (3 repos con actividad)
  yalo bo api  │ 2 commits
                │ abc1234 fix: endpoint de facturas
                │ def5678 feat: agregar campo descuento

LA BODEGA (1 repo con actividad)
  bodega ecommerce │ 1 commit
                    │ 9ef230c Edgardo: fix: prevenir freeze del navegador

Sin actividad: CORINSA, ULTIMATE LABS, EMSULA DOCTOR, NAI
```

### Límites para no explotar el contexto

- Máximo 10 commits por repo en el reporte
- Si un repo tiene más, indicar "+N commits más" y no listarlos todos
- No mostrar diffs — solo subject line del commit
- Si el usuario quiere el diff de algo específico, usar `/proyecto [alias]` o pedir explícitamente
