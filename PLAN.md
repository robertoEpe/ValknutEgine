# PLAN

Reglas del plan:
- El agente maestro toma la **primera tarea sin marcar** (`- [ ]`) cuyas dependencias estén hechas.
- Una tarea se marca `- [x]` solo cuando el revisor la aprobó y `tools/check` pasa en escritorio y web.
- Cada tarea tiene **criterios de aceptación (CA)**. Si no se pueden verificar, la tarea no está terminada.
- Solo el humano agrega, quita o reordena tareas. El maestro puede **dividir** una tarea en subtareas (T3.4a, T3.4b…) si es demasiado grande para una iteración, y debe anotarlo en PROGRESS.md.

---

## Fase 0 — Viabilidad (spikes). NO avanzar a Fase 1 sin completar todo.

- [ ] **T0.1 Toolchain y scripts.** Crear `tools/check.sh|.bat`, `build_desktop`, `build_web`, `build_editor`. Registrar en PROGRESS.md la versión de `odin version`.
  CA: los scripts existen y fallan con mensaje claro si falta algo (odin, libs de wgpu-native).
- [ ] **T0.2 Triángulo escritorio.** GLFW + wgpu-native, un triángulo WGSL, redimensionar ventana sin crash.
  CA: compila y corre; no hay errores de validación de wgpu en la consola.
- [ ] **T0.3 Triángulo web.** Mismo triángulo con `-target:js_wasm32`, `odin.js`, `wgpu.js`, `index.html`.
  CA: `build/web/` se genera; el humano confirma que se ve en Chrome/Edge (dejar instrucciones en PROGRESS.md).
- [ ] **T0.4 Spike de C en wasm.** Probar enlazar a `js_wasm32`: `stb/image`, `stb/truetype`, `stb/vorbis`, `cgltf`, `box2d`, `box3d`. Leer los README/scripts de build en `$(odin root)/vendor/<lib>`.
  CA: tabla en PROGRESS.md con ✅/❌ por biblioteca y por plataforma, y el comando exacto usado. Para cada ❌, una propuesta de alternativa (se marca `ESTADO: BLOQUEADO` si la alternativa cambia una decisión de CLAUDE.md).
- [ ] **T0.5 Spike ImGui escritorio.** Generar API C con `dear_bindings` (rama docking), compilar imgui + cimgui como biblioteca estática, bindings Odin mínimos, renderizador ImGui escrito en Odin sobre wgpu, plataforma GLFW.
  CA: ventana con la demo de ImGui funcionando (texto, botones, docking).
- [ ] **T0.6 Spike audio web.** Puente mínimo Odin ↔ WebAudio (`runtime/web/audio.js`) que reproduce un buffer PCM generado en Odin.
  CA: se oye un tono tras el primer clic del usuario (regla de autoplay de navegadores documentada).
- [ ] **T0.7 Spike ImGui en wasm (opcional, informativo).** Intentar compilar imgui/cimgui a wasm32 con clang sin Emscripten.
  CA: resultado documentado. Si falla, se confirma D3 (overlay propio en web).

## Fase 1 — Núcleo
- [ ] **T1.1 engine/core:** log con niveles, asignador de rastreo en debug con reporte de fugas, arena temporal por frame.
  CA: prueba `odin test` que detecta una fuga intencional.
- [ ] **T1.2 engine/core/math:** tipos (`Vec2/3/4`, `Mat4`, `Quat`) sobre `core:math/linalg`, utilidades de cámara (perspectiva y ortográfica con profundidad 0..1 de WebGPU).
  CA: pruebas de matrices y quaternions.
- [ ] **T1.3 Handles generacionales** (`Handle(T)`, pool) para recursos del motor.
  CA: pruebas de reutilización y detección de handle obsoleto.

## Fase 2 — Plataforma
- [ ] **T2.1 Interfaz `platform`:** crear ventana/canvas, tamaño, DPI, tiempo, `should_close`.
- [ ] **T2.2 Input:** teclado, ratón, rueda, texto (para ImGui), gamepad en escritorio. Estado "pressed/released/down" por frame.
  CA: demo que imprime eventos en ambas plataformas.
- [ ] **T2.3 Archivos:** lectura async por handle; escritorio síncrono, web con `fetch`.
- [ ] **T2.4 Bucle unificado** `engine.frame(dt)` con paso fijo para física (acumulador) en ambas plataformas.

## Fase 3 — Gráficos
- [ ] **T3.1 gfx/device:** init de instancia/adaptador/dispositivo (callbacks async en web), superficie, reconfigurar al redimensionar, manejo de errores de dispositivo.
- [ ] **T3.2 Texturas** con `stb_image` y mipmaps básicos.
- [ ] **T3.3 Sprite batch 2D** (atlas, color, rotación, orden por capa) + cámara 2D.
  CA: 10 000 sprites a 60 fps en escritorio (registrar fps en PROGRESS.md).
- [ ] **T3.4 Texto:** atlas con `stb_truetype`; texto de depuración con `stb_easy_font`.
- [ ] **T3.5 Mallas 3D + depth buffer + cámara 3D**, material sin luces.
- [ ] **T3.6 glTF con cgltf:** mallas, texturas base color, jerarquía de nodos (sin animación).
- [ ] **T3.7 Iluminación básica:** direccional + ambiente (Lambert/Blinn-Phong).
- [ ] **T3.8 Dibujo de líneas de depuración** 2D/3D.
- [ ] **T3.9 Render a textura** (necesario para el viewport del editor).

## Fase 4 — Audio
- [ ] **T4.1 Interfaz `audio`:** sonidos, música en streaming, volumen por bus (master/música/sfx).
- [ ] **T4.2 Backend miniaudio** (escritorio).
- [ ] **T4.3 Backend WebAudio** (web) usando el puente del spike T0.6.
- [ ] **T4.4 OGG con stb_vorbis** (decodificación completa para sfx, streaming para música).

## Fase 5 — Física
- [ ] **T5.1 physics2d:** mundo, cuerpos, formas, paso fijo, consultas (raycast), eventos de contacto.
- [ ] **T5.2 physics3d:** lo mismo con box3d.
- [ ] **T5.3 Dibujo de depuración** de ambas físicas usando T3.8.

## Fase 6 — Escena y API del juego
- [ ] **T6.1 scene:** entidades, componentes (Transform, Sprite, Mesh, RigidBody2D/3D, AudioSource, Camera), jerarquía.
- [ ] **T6.2 Serialización JSON** (`core:encoding/json`) de escenas, con versión de formato.
- [ ] **T6.3 `Game_API` y hot reload** con `core:dynlib` (escritorio). El estado sobrevive a la recarga.
- [ ] **T6.4 runtime/desktop y runtime/web** enlazando el juego estáticamente.

## Fase 7 — Editor (solo escritorio)
- [ ] **T7.1 Docking** + menú + guardado de layout.
- [ ] **T7.2 Viewport** (render a textura dentro de ventana ImGui) con cámara de editor.
- [ ] **T7.3 Jerarquía** de escena y **Inspector** de componentes.
- [ ] **T7.4 Navegador de assets.**
- [ ] **T7.5 Play / Pause / Stop** (copia del estado de escena y restauración).
- [ ] **T7.6 Gizmos** de traslación/rotación/escala.
- [ ] **T7.7 Abrir/guardar escenas;** botón "Build web".

## Fase 8 — Juegos de ejemplo y cierre
- [ ] **T8.1 Demo 2D:** plataformas con box2d, sprites, audio.
- [ ] **T8.2 Demo 3D:** escena glTF con box3d.
- [ ] **T8.3 Build web publicable** de ambas demos.
- [ ] **T8.4 README** de usuario y documentación de la API del motor.
