# Bardo en la Cocina

Co-op caótico de cocina para 1 a 4 jugadores, en el sillón (y más adelante online).
Hecho en **Godot 4.7** con **GDScript**.

## Cómo correrlo

1. Instalá [Godot 4.7](https://godotengine.org/download), versión estándar (no .NET).
2. Abrí Godot → *Import* → elegí el `project.godot` de esta carpeta.
3. F5 para jugar.

La primera vez que abrís el proyecto, Godot genera la carpeta `.godot/`. Está en el `.gitignore`: no se sube.

## Controles

| | Teclado izq. | Teclado der. | Joystick |
|---|---|---|---|
| Sumarse / agarrar / soltar | Espacio | Ctrl der. | A |
| Acción: tirar · mantener = picar | Shift izq. | Shift der. | X |
| Dash | Ctrl izq. | Enter | B |
| Moverse | WASD | Flechas | Stick izq. / cruceta |

Cada dispositivo se suma apretando **agarrar**. La cuenta regresiva arranca cuando entra el primero, y los demás se pueden sumar en cualquier momento.

## Cómo se juega (nivel de prueba)

Tomate, lechuga o cebolla del cajón → tabla de **PICAR** (mantené acción con las manos vacías) → al plato → **ENTREGA**.
Los platos entregados vuelven por **PLATOS** a los pocos segundos. Lo que se cae del borde se pierde (los platos vuelven).
Se pueden tirar ingredientes: si caen sobre una mesada o un plato, se quedan ahí.

Hay 4 estrellas por nivel. La 4ª está pensada para que haya que rejugarlo.

## Estructura

```
data/levels/          Niveles (.tres de LevelData)
scenes/main.tscn      Escena principal (instancia un Level)
scripts/
  autoload/           PlayerSlots (input por jugador), SaveService (guardado)
  data/               Catálogos: ingredientes, recetas, LevelData
  input/              SlotInput
  items/              Item, Ingredient, Plate
  level/              Level (arma el nivel y el ciclo de partida), OrderManager
  player/             Chef
  stations/           Mesada, cajón, tabla, tacho, entrega, devolución de platos
  ui/                 HUD
assets/               (próximamente) modelos, texturas, audio → van por Git LFS
```

## Armar niveles

Los niveles se dibujan en texto, en el campo `layout` del `.tres`. Cada letra es una celda de 1×1 m:

```
.  piso              (espacio)  vacío: el que pisa ahí se cae
S  punto de aparición   C  mesada          P  mesada con plato
K  tabla de picar       X  tacho           E  entrega
R  devolución de platos T/L/O  cajón de tomate / lechuga / cebolla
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

## Próximos pasos

- [ ] Probar y ajustar el feel (velocidades, dash, tiro)
- [ ] Modelos de KayKit Restaurant Bits en lugar del greybox
- [ ] Cocción (ollas y sartenes) con riesgo de incendio + matafuego
- [ ] Platos sucios y pileta
- [ ] Mecánicas de nivel que se mueven
- [ ] Selector de niveles con estrellas
- [ ] Online: ENet + Tailscale, después noray o EOS
- [ ] Guardado en la nube
