# Bardo en la Cocina

Co-op caótico de cocina para 1 a 4 jugadores, en el sillón (y más adelante online).
Hecho en **Godot 4.7** con **GDScript**.

## Cómo correrlo

1. Instalá [Godot 4.7](https://godotengine.org/download), versión estándar (no .NET).
2. Abrí Godot → *Import* → elegí el `project.godot` de esta carpeta.
3. F5 para jugar. El recorrido es **Menú → Lobby → Elegir nivel → Nivel**.

La primera vez que abrís el proyecto, Godot genera la carpeta `.godot/`. Está en el `.gitignore`: no se sube.

## Controles

| | Teclado izq. | Teclado der. | Xbox | PlayStation |
|---|---|---|---|---|
| Moverse | WASD | Flechas | Stick izq. / cruceta | Stick izq. / cruceta |
| Sumarse / agarrar / soltar | Espacio | Ctrl der. | A | Cruz |
| Acción: tirar · mantener = picar / usar matafuego | Shift izq. | Shift der. | X | Cuadrado |
| Dash | Ctrl izq. | Enter | B | Círculo |
| Pausa | Esc / P | Esc / P | Menu | Options |
| Menús: elegir / volver | Enter / Esc | Enter / Esc | A / B | Cruz / Círculo |

Los botones de joystick se leen por **posición**, así que cualquier mando funciona igual (Xbox, PlayStation, genéricos). Los menús también se manejan con cualquier joystick, con el teclado o con el mouse. La tabla también está dentro del juego, en **Controles**.

Cada dispositivo se suma apretando **agarrar**. La cuenta regresiva arranca cuando entra el primero, y los demás se pueden sumar en cualquier momento.

## Cómo se juega

**Lo básico:** ingrediente del cajón → tabla de **PICAR** (mantené acción con las manos vacías) → al plato → **ENTREGA**.
Los platos entregados vuelven por **PLATOS** a los pocos segundos.

**Cocción:**
- **Sopas:** 3 ingredientes picados (tomate o cebolla) en la **olla** sobre la hornalla. Cuando está lista, acercale un plato para servir.
- **Hamburguesas:** carne picada en la **sartén** sobre la hornalla. Después se sirve en un plato con pan (y lechuga picada, si es la completa).
- Barra verde: se está cocinando. Celeste llena: está lista. Roja titilando: se está pasando, y si llega al final se **quema** y la **hornalla se prende fuego**. Desde que queda lista hasta que se quema pasan 8 s.
- El fuego se contagia a las estaciones vecinas cada 5 s. Lo que está prendido fuego no se puede usar.
- **Matafuego:** agarralo y mantené acción apuntando al fuego.
- Una olla o sartén quemada se vacía en el **TACHO**.

**Caos:**
- Se pueden tirar ingredientes. Si caen sobre una mesada, un plato o una olla, se quedan ahí.
- Lo que se cae del borde se pierde. Los platos, las ollas, las sartenes y el matafuego vuelven a su lugar.

**Lobby:** cada jugador se suma y elige cocinero y color con su propio control: izquierda/derecha cambia el color, arriba/abajo el cocinero, agarrar = listo, dash = no listo. Cuando todos están listos, se pasa a elegir nivel.

**Niveles y desbloqueo:** los niveles están agrupados en secciones (en `SECTIONS` de `scripts/autoload/game.gd`).
- Un nivel se habilita con **al menos 1★ en el nivel anterior**.
- El primer nivel de una sección, además, pide **la mitad de las estrellas posibles de la sección anterior**, redondeando para arriba si el total es impar.
- Para probar sin restricciones, poné `UNLOCK_ALL = true` en `game.gd`.

Por ahora hay tres niveles: 1-1 (ensaladas), 1-2 (sopas y hamburguesas) y 2-1 (todo junto).

**Combo de propinas:** la propina depende de qué tan rápido entregues. Si entregás el pedido **más viejo** (el primero de la fila), la propina se multiplica por el combo actual y el combo sube: x1 → x2 → x3 → x4. Entregar uno fuera de orden, o dejar que se venza un pedido, lo vuelve a x1.

**Pausa:** Esc, P o Menu/Options. Desde ahí podés reiniciar, ver los controles, cambiar opciones, volver a elegir nivel o salir del juego.

## Opciones

Desde el menú principal o la pausa. Se guardan en `user://settings.cfg` y se aplican al instante:

- **Modo de ventana:** ventana, sin bordes o pantalla completa (exclusiva)
- **Resolución:** solo en modo ventana
- **VSync:** activada, desactivada, adaptativa o mailbox
- **Tope de FPS:** sin límite, 30–360
- **Mostrar FPS**
- **Antialiasing (MSAA):** desactivado, 2x, 4x u 8x
- **Escala de render 3D:** 50–100 %, para ganar rendimiento
- **Sombras**
- **Volumen general**
- **Idioma:** castellano (AR) o inglés (US), con banderas. Se cambia al instante
- **Vibración:** desactivada o 25–100 % (al hacer dash, tirar, caerse o cuando algo se prende fuego)
- **Tamaño de la interfaz:** 75–150 %
- **Reasignar controles:** los dos esquemas de teclado y los botones del joystick. Si elegís una tecla que ya está en uso, se intercambian

La interfaz escala con el tamaño de la ventana, y las pantallas de menú scrollean si el contenido no entra (por ejemplo, a 720p).

> Al probar desde el editor, si el juego corre embebido en la ventana del editor, los modos de ventana y la resolución no se ven. Para probarlos, desactivá *Embed Game* en la pestaña Game o usá un build exportado.

Hay 4 estrellas por nivel. La 4ª está pensada para que haya que rejugarlo.

## Estructura

```
data/levels/          Niveles (.tres de LevelData)
scenes/main.tscn      Menú principal
scenes/lobby.tscn     Lobby (cocinero y color por jugador)
scenes/level_select.tscn  Selección de nivel por secciones
scenes/level.tscn     Escena de nivel (carga el nivel elegido)
scripts/
  autoload/           PlayerSlots (input por jugador), SaveService (guardado), Game (niveles y escenas), Settings (opciones)
  i18n/               Idiomas (I18n) y traducciones al inglés
  data/               Catálogos: ingredientes, recetas, cocineros y colores, LevelData
  input/              SlotInput
  fx/                 Fuego, barras de progreso 3D
  items/              Item, Ingredient, Plate, olla, sartén, matafuego, Combine (reglas de combinación)
  level/              Level (arma el nivel y el ciclo de partida), OrderManager
  player/             Chef, ChefModel (aspecto del cocinero)
  stations/           Mesada, cajón, tabla, hornalla, tacho, entrega, devolución de platos
  ui/                 HUD, menú principal, lobby, selección de nivel, pausa/resultados, controles, opciones, reasignación
assets/ui/flags/      Banderas (SVG) del selector de idioma
assets/               (próximamente) modelos, texturas, audio → van por Git LFS
tools/                Scripts de ayuda (chequeo de traducciones)
```

## Armar niveles

Los niveles se dibujan en texto, en el campo `layout` del `.tres`. Cada letra es una celda de 1×1 m:

```
.  piso              (espacio)  vacío: el que pisa ahí se cae
S  punto de aparición   C  mesada          P  mesada con plato
F  mesada con matafuego K  tabla de picar  X  tacho
H  hornalla con olla    J  hornalla con sartén
E  entrega              R  devolución de platos
Cajones: T tomate · L lechuga · O cebolla · M carne · B pan
```

En el mismo `.tres` van la duración, las recetas posibles y los umbrales de las 4 estrellas.

## Idiomas

Los textos se escriben en castellano directamente en el código: ese texto es la clave de traducción.
El inglés está en `scripts/i18n/strings_en.gd`. Si agregás un texto, sumá su traducción ahí y corré:

```
python tools/check_translations.py
```

El script avisa si a algún texto le falta la traducción.

- Textos fijos de `Label`/`Button`: se asignan en castellano y Godot los traduce solo.
- Textos armados en código (con números, etc.): `I18n.t("...")`, y se rearman en `NOTIFICATION_TRANSLATION_CHANGED`.

## Reglas de arquitectura

Están pensadas para poder sumar online sin reescribir todo.

1. **El gameplay nunca lee `Input` directo.** Siempre usa `PlayerSlots.get_input(slot)`. Un slot puede venir de un teclado, un joystick o, más adelante, de la red.
2. **El host es la autoridad.** Todo lo que cambia el estado (movimiento, items, pedidos, puntaje) corre solo si `multiplayer.is_server()`. En partida local eso siempre da `true`, así que no molesta.
3. **El guardado pasa solo por `SaveService`.** Para sumar nube (EOS o Steam Cloud) se toca únicamente ese archivo.
4. **El greybox se arma en código** (`_build_body()`, `_build_visual()`). Para meter modelos reales (KayKit, Tripo) se reemplazan esas funciones.

## Gráficos

- **Cocina, comida, ollas, platos, piso y paredes:** [KayKit Restaurant Bits](https://kaylousberg.itch.io/restaurant-bits) de Kay Lousberg (CC0), en `assets/kaykit/restaurant_bits/`. Todo se usa a escala 0,5 porque KayKit trabaja con celdas de 2 m y el juego con celdas de 1 m.
- **Tacho, matafuego y campanita:** hechos en código (`scripts/visual/props.gd`) con el mismo estilo low-poly.
- `ModelLib` (`scripts/visual/model_lib.gd`) carga los modelos. Si alguno falta o Godot todavía no lo importó, la estación o el ítem vuelve a su versión greybox, así que nunca se rompe el juego.
- Las estaciones orientan el frente hacia el piso libre que tienen al lado.
- **Decorado** (`KitchenDecor`): pared del fondo y paredes laterales, campanas sobre las hornallas de la fila de arriba, alacenas y estantes con frascos, heladera y bacha en las esquinas. Es solo visual: lo que se tira afuera sigue cayendo y reaparece.
- **Estilo toon** (`Toon`): todos los materiales usan difuso toon y sin especular, así las sombras quedan en bloques. `ModelLib` lo aplica a cada modelo que carga.
- **Contornos** (`OutlineOverlay` + `outline.gdshader`): un quad pegado a la cámara que detecta bordes con los buffers de profundidad y normales (post-proceso, sin duplicar mallas). Se puede apagar en Opciones.
- **Luz:** sol cálido con sombras, luz de relleno fría desde atrás, ambiente alto, glow suave para el fuego y SSAO opcional (Opciones → Oclusión ambiental).
- **Cocineros:** estilo Overcooked, sin brazos y con manos y pies sueltos (`ChefModel`). Se animan por código, sin esqueleto (`ChefAnimator`): respiración, pasos con rebote y bamboleo, squash & stretch en el dash, manos que cargan, pican, usan el matafuego y tiran, y festejo al terminar el turno. El mismo animador se usa en la vista previa del lobby.

## Assets y Git LFS

Los binarios (modelos, texturas, audio, `.blend`) van por **Git LFS** según el `.gitattributes`. Antes del primer commit con assets, corré una vez en tu máquina:

```
git lfs install
```

## Créditos

- KayKit Restaurant Bits — Kay Lousberg (www.kaylousberg.com), licencia CC0.

## Cómo trabajamos (humanos y agentes de IA)

Las reglas de trabajo están en [`AGENTS.md`](AGENTS.md): flujo de git (el agente commitea, el
push es manual, rutas explícitas, cuidado con LFS), validación (`gdparse`,
`check_translations.py`), convenciones de arquitectura y una tarea por sesión.

- **Claude Code** lo lee a través de `CLAUDE.md`.
- **Gemini CLI** lo lee por `.gemini/settings.json`.
- **OpenCode, Codex, Cursor y la mayoría de los agentes** leen `AGENTS.md` directo.

## Roadmap

El plan completo, por fases, está en [ROADMAP.md](ROADMAP.md).
