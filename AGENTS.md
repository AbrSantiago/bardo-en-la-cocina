# AGENTS.md — Guía para agentes de IA (y humanos nuevos)

Este archivo es la fuente única de instrucciones para cualquier agente que trabaje en el repo
(Claude, Gemini CLI, OpenCode, Codex, Cursor, Copilot, etc.). `CLAUDE.md` y
`.gemini/settings.json` solo apuntan acá. Si cambiás una regla, cambiala en este archivo.

## Qué es

**Bardo en la Cocina**: juego cooperativo caótico de cocina estilo Overcooked 2. Proyecto
personal, no comercial, para jugar con amigos. Co-op local de 2 a 4 jugadores (teclado dividido
+ joysticks); online más adelante.

- Motor: **Godot 4.7.2**, renderer Forward+, física Jolt, `physics_interpolation` activado,
  FPS sin tope (`run/max_fps=0`).
- Lenguaje: **GDScript tipado**.
- Assets: KayKit Restaurant Bits (CC0) en `assets/kaykit/`, binarios con **Git LFS**.

## Antes de tocar nada

1. Leé `README.md` (arquitectura, estructura, decisiones) y `ROADMAP.md` (qué está hecho y
   qué falta). Son la fuente de verdad del estado del proyecto.
2. Una tarea por sesión o chat (ej.: "partículas", "sonido", "platos sucios + bacha"). No
   mezcles features.

## Comunicación con el dueño del repo

- Respondé en **español rioplatense**, también al retomar una sesión o después de un resumen
  de contexto.
- Cuando implementes algo, aclará **qué tecnología o librería usás en cada parte**.
- Al terminar: qué cambió, **el nombre del commit** y qué tiene que probar él en el editor.
- No digas que algo "funciona" si no lo corriste: decí que parsea o que pasa los chequeos, y
  qué falta probar.
- Cuando la tarea quede terminada y commiteada, avisá explícitamente:
  **"✅ Tarea cerrada. Es buen momento para abrir un chat/sesión nueva para lo siguiente:
  <próxima tarea sugerida>"**. Antes, dejá `README.md` y `ROADMAP.md` al día. Si la sesión se
  alarga mucho o se mezclan temas, avisá también. Así el contexto de cada sesión queda acotado.

## Flujo de git (obligatorio)

- **El agente hace los commits; el push lo hace el dueño.** Nunca hagas push.
- Mensajes en español, estilo convencional: `feat:`, `fix:`, `chore:`, `docs:`, `refactor:`.
  Título corto y cuerpo con viñetas si hace falta.
- **Agregá rutas explícitas.** Nada de `git add -A` ni `git add .`: si la máquina no tiene
  `git-lfs`, se re-agregan los binarios crudos en vez de los punteros LFS.
- Antes de cada commit, revisá `git ls-files --others --exclude-standard` y sumá los `.uid` e
  `.import` nuevos que haya generado Godot. Si no, quedan archivos sin versionar.
- Si `git status` muestra modificados `assets/kaykit/*.bin` o `*.png` sin que los hayas tocado,
  son punteros LFS vistos sin `git-lfs`: **no los commitees**.
- Un aviso del hook `post-commit` diciendo que falta `git-lfs` es esperable en entornos sin LFS.
- Assets binarios nuevos (`.glb`, `.gltf` + `.bin`, `.png`, `.ogg`, `.wav`…) van por LFS: ver
  `.gitattributes`.

## Validación

El agente puede no tener Godot para ejecutar el juego. Mínimo:

- `gdparse` (de `gdtoolkit`, `pip install gdtoolkit`) sobre todo `.gd` que toques.
- `python tools/check_translations.py` si tocaste textos visibles (tiene que dar 0 faltantes).
- Si podés correr Godot headless: `godot --headless --editor --quit` para que importe y chequee.

## Reglas de arquitectura

- **Input:** el gameplay nunca lee `Input` directamente. Todo pasa por `SlotInput` /
  `PlayerSlots` (slots kb1/kb2/joystick, remapeo, vibración, navegación de menús con
  joystick incluida).
- **Autoridad:** patrón host-authority (`multiplayer.is_server()`) desde ya, pensando en el online.
- **Autoloads** (en este orden): `Settings`, `SaveService`, `Game`, `PlayerSlots`.
- **i18n:** las claves son el texto en español. El inglés va en `scripts/i18n/strings_en.gd`.
  En código se usa `I18n.t()` o `tr()`. Los nombres de teclas se arman en `I18n`.
- **Opciones nuevas:** van en `Settings` (se guardan en `ConfigFile` y se aplican en `apply()`),
  con una fila en `OptionsScreen` y su traducción.
- **Guardado:** `SaveService` en `user://save.json` (estrellas y récords por nivel).
- **Niveles:** recursos `.tres` en `data/levels/` con layout ASCII (leyenda en README).
  Secciones y desbloqueo en `Game` (`SECTIONS`, `UNLOCK_ALL` para pruebas).
- **Modelos:** siempre vía `ModelLib` (escala 0,5: KayKit usa celdas de 2 m y el juego de 1 m).
  Si falta un modelo, cae a greybox; el juego nunca se rompe por un asset.
- **Visual:** toon (`Toon.apply`/`Toon.setup`, se aplica solo desde `ModelLib` e
  `Item.make_mat`), contornos por post-proceso (`OutlineOverlay` + `outline.gdshader`), sin glow.
  Decorado de la cocina en `KitchenDecor` (solo visual, sin colisión).
- **Cocineros:** `ChefModel` (sin rig, manos y pies sueltos) + `ChefAnimator` (animación
  procedural). Estilos y colores en `ChefStyles`.
- Código y comentarios en español, con tipos explícitos. Funciones chicas, nombres claros.

## Estructura rápida

```
scripts/autoload/   Settings, SaveService, Game, PlayerSlots
scripts/data/       ingredientes, recetas, niveles, estilos de cocinero
scripts/items/      Item, Ingredient, Plate, Pot, FryingPan, Extinguisher...
scripts/stations/   Station y derivadas (Counter, Crate, Stove, ChoppingBoard...)
scripts/player/     Chef, ChefModel, ChefAnimator
scripts/level/      Level, OrderManager, KitchenDecor
scripts/ui/         menús, lobby, opciones, remapeo, HUD
scripts/visual/     ModelLib, Props, Toon, OutlineOverlay + shader
scripts/i18n/       I18n, StringsEn
data/levels/        niveles .tres
tools/              check_translations.py
```
