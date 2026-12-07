# Roadmap — Bardo en la Cocina

Las fases van más o menos en orden, pero no son rígidas: lo de cada fase se puede mezclar si algo pinta antes.
La regla general es **gameplay primero, arte después**: con greybox se ve rápido si algo es divertido.

## Fase 1 — Base jugable ✅
- [x] Co-op local 1–4 (teclado partido + joysticks), sumarse en cualquier momento
- [x] Moverse, dash, agarrar, soltar, tirar
- [x] Picar, platos, entrega, devolución de platos, tacho
- [x] Pedidos con tiempo, propina, 4 estrellas por nivel, récord guardado
- [x] Cocción: ollas (sopas) y sartenes (hamburguesas)
- [x] Fuego que se propaga + matafuego
- [x] Niveles dibujados en texto (`LevelData`)
- [x] Framerate libre (interpolación de física)

## Fase 2 — Estructura de juego (en curso)
- [x] Menú principal con selector de niveles (estrellas y récord)
- [x] Menú de pausa: continuar, reiniciar, elegir nivel, salir
- [x] Pantalla de resultados con reintentar / siguiente nivel
- [x] Opciones de video y audio: modo de ventana, resolución, VSync, tope de FPS, contador de FPS, MSAA, escala 3D, sombras, volumen
- [x] Pantalla de controles (Xbox y PlayStation por separado); menús con cualquier joystick
- [x] Idioma castellano (AR) / inglés (US) con banderas
- [x] Vibración, tamaño de interfaz, reasignación de teclado y joystick
- [x] Menús con scroll y UI que escala con la ventana
- [ ] Modo daltónico (investigar primero: qué colores distinguen ingredientes y jugadores)
- [x] Secciones y desbloqueo: 1★ en el nivel anterior + la mitad de las estrellas de la sección anterior
- [x] Lobby: cada jugador elige cocinero y color con su control
- [x] Combo de propinas x1–x4 por entregar en orden
- [ ] Editor de cocinero (accesorios, gorros, caras) cuando haya modelos reales
- [ ] Recordar el cocinero/color elegido por cada dispositivo

## Fase 3 — Más gameplay
- [ ] Platos sucios + pileta para lavarlos
- [ ] Nuevas estaciones: horno (pizza), freidora (papas), parrilla
- [ ] Recetas de más pasos (ej. pizza: masa + salsa + queso → horno)
- [ ] Mecánicas de nivel que se mueven:
  - [ ] cintas transportadoras
  - [ ] mesadas o plataformas que se desplazan y separan la cocina
  - [ ] piso resbaloso (hielo)
  - [ ] pasarelas que aparecen y desaparecen
- [ ] Obstáculos: algo que cruza la cocina, ratas que se roban comida
- [ ] Modo versus (2 equipos)

## Fase 4 — Arte y sonido
- [x] Escenarios y comida con KayKit Restaurant Bits (estaciones, ingredientes por estado, ollas, sartenes, platos, piso, pared)
- [x] Tacho, matafuego y campanita low-poly propios
- [x] Decoración: paredes laterales, campanas sobre las hornallas, alacenas, estantes, heladera y bacha
- [ ] Esquinas de mesadas (piezas de esquina de KayKit según vecinos)
- [ ] Personajes propios (Tripo o Hunyuan3D → limpieza en Blender)
- [x] Cocineros estilizados con manos y pies sueltos (sin rig) y animación procedural: caminar, dash con squash & stretch, cargar, picar, matafuego, tirar, festejo
- [x] Shader toon + contornos (post-proceso por profundidad/normales) + iluminación (sol cálido, relleno frío, SSAO, glow)
- [ ] Partículas: humo de cocción, chispas, polvo del dash
- [ ] Sonido: picar, freír, hervir, fuego, matafuego, campana de entrega, música por nivel
- [ ] UI con estilo propio (fuente, íconos de ingredientes en los pedidos)

## Fase 5 — Online
- [ ] Host/cliente con ENet (`MultiplayerAPI` de Godot)
- [ ] Inputs de clientes → `SlotInput` del host; estado sincronizado (`MultiplayerSynchronizer`)
- [ ] Partidas mixtas: varios jugadores locales por cada máquina
- [ ] Probar con Tailscale; después conexión sin VPN (noray o Epic Online Services)
- [ ] Lobby online (código de sala o invitación)

## Fase 6 — Nube y distribución
- [ ] Guardado en la nube (EOS Player Data Storage), solo cambiando `SaveService`
- [ ] Export para Windows (+ Linux)
- [ ] Builds por GitHub Releases o itch.io privado

## Fase 7 — Campaña
- [ ] Mapa de mundos con niveles desbloqueables
- [ ] Mundos temáticos (idea: cocina argentina — parrilla/asado, empanadas, milanesas, pizza de muzza, choripán)
- [ ] 20–30 niveles
- [ ] Modo arcade / horda con pedidos infinitos

## Deuda técnica (cuando moleste)
- [ ] Pasar catálogos de ingredientes y recetas a Resources editables desde el inspector
- [ ] Tests de reglas puras (recetas, combinaciones) con GUT
- [ ] Reemplazar el greybox armado en código por escenas (`.tscn`) cuando haya modelos
