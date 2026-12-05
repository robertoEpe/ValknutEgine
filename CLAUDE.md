# Proyecto: Motor de videojuegos en Odin (nombre de trabajo: "Forja")

Este archivo lo leen TODOS los agentes en cada iteración. Es la ley del proyecto.

## Objetivo
Un motor de videojuegos escrito en **Odin** que corre en:
- **Escritorio** (Windows / Linux / macOS) con `vendor:wgpu` (wgpu-native) + `vendor:glfw`.
- **Web** (`-target:js_wasm32`) con WebGPU del navegador vía `vendor:wgpu` + `wgpu.js` + `odin.js`.

Tres productos separados que funcionan juntos:
1. **engine/**: biblioteca (colección de paquetes Odin). No sabe nada del editor ni del juego.
2. **editor/**: ejecutable de escritorio con Dear ImGui. Usa el motor y carga el juego como biblioteca dinámica (hot reload).
3. **game/**: el código del juego. Se compila como DLL/.so/.dylib para el editor, y se enlaza de forma estática en los ejecutables finales (escritorio y web).

## Bibliotecas (decididas, no cambiar sin aprobación humana)
| Área | Escritorio | Web |
|---|---|---|
| Gráficos | `vendor:wgpu` (wgpu-native) | `vendor:wgpu` (WebGPU del navegador, `wgpu.js`) |
| Ventana / eventos | `vendor:glfw` | `core:sys/wasm/js` (canvas + eventos del DOM). GLFW NO existe en web |
| GUI | Dear ImGui (vía `dear_bindings` → cimgui, C++ compilado) | Ver decisión D3 |
| Audio | `vendor:miniaudio` | WebAudio mediante puente JS propio. miniaudio NO soporta `js_wasm32` sin Emscripten |
| Decodificación OGG | `vendor:stb/vorbis` | `vendor:stb/vorbis` (si compila a wasm; ver Fase 0) |
| Física 2D | `vendor:box2d` | `vendor:box2d` (verificar wasm en Fase 0) |
| Física 3D | `vendor:box3d` | `vendor:box3d` (verificar wasm en Fase 0) |
| Imágenes | `vendor:stb/image` | ídem |
| Fuentes | `vendor:stb/truetype`, `vendor:stb/easy_font` (debug) | ídem |
| glTF | `vendor:cgltf` | ídem (verificar wasm en Fase 0) |

## Decisiones de arquitectura
- **D1. Capa de plataforma.** Todo lo que dependa de la plataforma vive en `engine/platform/` con archivos separados por etiqueta de build (`#+build !js` / `#+build js`). El resto del motor solo usa la interfaz de `platform`.
- **D2. Bucle principal.** En escritorio, `for !platform.should_close() { step() }`. En web, el navegador llama a `step` exportado (`@export step :: proc(dt: f64) -> bool`). El motor expone un único `engine.frame(dt)` para que ambos caminos sean iguales.
- **D3. ImGui en web.** El **editor es solo de escritorio**. En web, ImGui es opcional (overlay de depuración) y se aborda en la fase final solo si el spike de Fase 0 demuestra que cimgui compila a wasm32 sin Emscripten. Si no, se usa un overlay de depuración propio con `stb_easy_font`.
- **D4. Juego ↔ motor.** El juego expone una tabla de procedimientos (`Game_API`: `init`, `update`, `fixed_update`, `render`, `shutdown`, `memory_size`, `hot_reloaded`). El estado del juego vive en un bloque de memoria que pertenece al host para sobrevivir al hot reload.
- **D5. Archivos.** Nada fuera de `engine/platform` importa `core:os`. La carga de archivos pasa por `engine/assets` (en web usa `fetch` asíncrono vía JS; en escritorio, lectura síncrona). Toda la API de assets es asíncrona por handle, aunque en escritorio se resuelva al instante.
- **D6. Memoria.** Asignadores explícitos. En debug, `mem.Tracking_Allocator` y reporte de fugas al cerrar. Arena por frame para datos temporales (`context.temp_allocator` liberado cada frame).
- **D7. Shaders.** WGSL únicamente. Los uniforms respetan el alineamiento de WGSL (vec3 → 16 bytes).
- **D8. Coordenadas.** Mano derecha, Y hacia arriba, metros. 2D: píxeles convertidos a metros para Box2D con una constante única `PIXELS_PER_METER`.

## Estructura de carpetas
```
engine/            colección "engine"
  core/            log, math, tiempo, asignadores, handles
  platform/        ventana, input, archivos, tiempo (desktop.odin / web.odin)
  gfx/             dispositivo wgpu, superficie, pipelines, sprites, mallas, texto, cámara
  audio/           interfaz + backend_miniaudio.odin + backend_web.odin
  physics2d/       envoltura de box2d
  physics3d/       envoltura de box3d
  assets/          carga async, imágenes, fuentes, glTF, audio
  scene/           entidades, componentes, serialización JSON
  debug/           overlay de texto, dibujo de líneas, estadísticas
editor/            ejecutable de escritorio (ImGui)
game/              paquete del juego (DLL para el editor, estático para runtimes)
runtime/desktop/   main de escritorio que enlaza el juego estáticamente
runtime/web/       main js_wasm32 + index.html + odin.js + wgpu.js + audio.js
third_party/imgui/ salida de dear_bindings + imgui C++ + script de build
tests/             pruebas `odin test`
tools/             scripts de build
```

## Comandos (los crea la Fase 0; mantenerlos actualizados aquí)
- Verificar todo: `./tools/check.sh` (o `tools\check.bat`). Debe ejecutar `odin check` en cada paquete con `-vet -strict-style` para escritorio y para `-target:js_wasm32`.
- Build escritorio: `./tools/build_desktop.sh`
- Build web: `./tools/build_web.sh` → `build/web/`, servir con `python -m http.server` desde ahí.
- Build editor + juego (hot reload): `./tools/build_editor.sh`
- Pruebas: `odin test tests -all-packages`

## Reglas para todos los agentes
1. **No inventes APIs.** Antes de usar cualquier procedimiento de `vendor:` o `core:`, búscalo en `$(odin root)/vendor/...` o `$(odin root)/core/...` con grep. Si no existe, no lo uses.
2. **Las dos plataformas compilan siempre.** Ningún cambio se da por terminado si `odin check` falla en escritorio o en `js_wasm32`.
3. **Capas.** `engine` nunca importa `editor` ni `game`. `game` solo importa `engine`. `editor` importa `engine` y carga `game` dinámicamente.
4. **Una tarea a la vez.** Cambios pequeños y enfocados en la tarea actual del PLAN.
5. **Sin código muerto ni TODO sin registrar.** Si algo queda pendiente, se anota en `PROGRESS.md` en "Deuda técnica".
6. **Estilo Odin:** `snake_case` para procedimientos y variables, `Ada_Case` para tipos, `SCREAMING_CASE` para constantes. `defer` para liberar recursos justo después de crearlos.
7. **Recursos wgpu:** todo `*Create*` tiene su `*Release` correspondiente.
8. **Nunca** cambies las decisiones de este archivo ni la lista de bibliotecas. Si crees que una decisión es incorrecta, escribe `ESTADO: BLOQUEADO` en `PROGRESS.md` con la explicación.
