# Bardo en la Cocina

Co-op caótico de cocina para 1 a 4 jugadores, en el sillón (y más adelante online).
Hecho en **Godot 4.7** con **GDScript**.

## Cómo correrlo

1. Instalá [Godot 4.7](https://godotengine.org/download), versión estándar (no .NET).
2. Abrí Godot → *Import* → elegí el `project.godot` de esta carpeta.
3. F5 para jugar. Arranca en el menú: elegí un nivel con flechas + Enter, joystick o mouse.

La primera vez que abrís el proyecto, Godot genera la carpeta `.godot/`. Está en el `.gitignore`: no se sube.

## Controles

| | Teclado izq. | Teclado der. | Joystick |
|---|---|---|---|
| Sumarse / agarrar / soltar | Espacio | Ctrl der. | A |
| Acción: tirar · mantener = picar / usar matafuego | Shift izq. | Shift der. | X |
| Dash | Ctrl izq. | Enter | B |
| Pausa | Esc / P | Esc / P | Start |
| Moverse | WASD | Flechas | Stick izq. / cruceta |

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

**Niveles:** `1-1` (ensaladas) y `1-2` (sopas y hamburguesas). Para sumar uno, se crea su `.tres` en `data/levels/` y se agrega a `LEVEL_PATHS` en `scripts/autoload/game.gd`.

**Pausa:** Esc, P o Start. Desde ahí podés reiniciar, volver a elegir nivel o salir del juego.

Hay 4 estrellas por nivel. La 4ª está pensada para que haya que rejugarlo.

## Estructura

```
data/levels/          Niveles (.tres de LevelData)
scenes/main.tscn      Menú principal (selector de niveles)
scenes/level.tscn     Escena de nivel (carga el nivel elegido)
scripts/
  autoload/           PlayerSlots (input por jugador), SaveService (guardado), Game (niveles y escenas)
  data/               Catálogos: ingredientes, recetas, LevelData
  input/              SlotInput
  fx/                 Fuego, barras de progreso 3D
  items/              Item, Ingredient, Plate, olla, sartén, matafuego, Combine (reglas de combinación)
  level/              Level (arma el nivel y el ciclo de partida), OrderManager
  player/             Chef
  stations/           Mesada, cajón, tabla, hornalla, tacho, entrega, devolución de platos
  ui/                 HUD, menú principal, menú de pausa/resultados
assets/               (próximamente) modelos, texturas, audio → van por Git LFS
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

## Reglas de arquitectura

Están pensadas para poder sumar online sin reescribir todo.

1. **El gameplay nunca lee `Input` directo.** Siempre usa `PlayerSlots.get_input(slot)`. Un slot puede venir de un teclado, un joystick o, más adelante, de la red.
2. **El host es la autoridad.** Todo lo que cambia el estado (movimiento, items, pedidos, puntaje) corre solo si `multiplayer.is_server()`. En partida local eso siempre da `true`, así que no molesta.
3. **El guardado pasa solo por `SaveService`.** Para sumar nube (EOS o Steam Cloud) se toca únicamente ese archivo.
4. **El greybox se arma en código** (`_build_body()`, `_build_visual()`). Para meter modelos reales (KayKit, Tripo) se reemplazan esas funciones.

## Assets y Git LFS

Los binarios (modelos, texturas, audio, `.blend`) van por **Git LFS** según el `.gitattributes`. Antes del primer commit con assets, corré una vez en tu máquina:

```
git lfs install
```

## Roadmap

El plan completo, por fases, está en [ROADMAP.md](ROADMAP.md).
