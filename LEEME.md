# Loop de agentes para el motor en Odin

## Qué hay aquí
| Archivo | Para qué sirve |
|---|---|
| `CLAUDE.md` | Reglas, arquitectura y bibliotecas. Todos los agentes lo leen siempre. |
| `PLAN.md` | Fases y tareas con criterios de aceptación. El maestro marca lo hecho. |
| `PROGRESS.md` | Estado (`EN_CURSO` / `BLOQUEADO` / `COMPLETADO`), bitácora, bloqueos, deuda técnica. |
| `PROMPT_MAESTRO.md` | El prompt del agente maestro. Se envía en cada iteración. |
| `.claude/agents/coder.md` | Subagente que escribe código. |
| `.claude/agents/reviewer.md` | Subagente que revisa (solo lectura + comprobaciones). |
| `.claude/settings.json` | Permisos para que el loop corra sin pedir aprobación por cada comando. |
| `loop.sh` / `loop.ps1` | Ejecutan iteraciones hasta terminar o bloquearse. |

## Cómo funciona
Cada iteración es una sesión nueva de Claude Code (contexto limpio). Así no se llena el contexto:
la memoria del proyecto vive en `PLAN.md`, `PROGRESS.md` y git.

```
loop.sh ──► maestro: lee PLAN/PROGRESS → elige 1 tarea → spec
                │
                ├─► coder: implementa + odin check
                ├─► reviewer: diff + check + lista de bugs ──► RECHAZADO → coder (máx. 3)
                │
                └─► maestro: verifica, marca [x], bitácora, git commit
```

## Pasos
1. Instala Odin (reciente), Git, Claude Code, Python 3 y un compilador C/C++ (clang o MSVC).
2. Descarga las bibliotecas de wgpu-native (ver docs de `vendor:wgpu`) y colócalas donde indica `$(odin root)/vendor/wgpu`.
3. En Linux/macOS, compila las libs de `vendor` que lo requieran (box2d, box3d, stb, cgltf, miniaudio) con los scripts de cada carpeta. En Windows vienen precompiladas casi todas.
4. Clona Dear ImGui (rama `docking`) y `dear_bindings` en `third_party/` (el loop no tiene acceso a internet para descargarlos).
5. `git init && git add -A && git commit -m "inicio"`
6. Prueba una iteración a mano: `claude` y pega el contenido de `PROMPT_MAESTRO.md`. Observa.
7. Si va bien: `./loop.sh 5` (o `.\loop.ps1 -Max 5`) y revisa los resultados. Luego más iteraciones.
8. Cuando el loop pare con `BLOQUEADO`, lee "Bloqueos" en `PROGRESS.md`, decide, edita y cambia a `ESTADO: EN_CURSO`.
