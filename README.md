# Umbra & Lumen

Juego de pelea 2D *airdasher* en Godot 4.8 con estética de cartoon de los años 30 y gama oscura.
Todo el arte se dibuja por código y el audio lo genera un script: no hay recursos de terceros.

**Jugar:** doble clic en `Jugar.bat`. **Editar:** `Jugar.bat editor`, o importa `project.godot` desde Godot.

## Controles

| Acción | Jugador 1 | Jugador 2 | Mando |
|---|---|---|---|
| Moverse / saltar | W A S D (o espacio) | Flechas | Cruceta / stick |
| Ligero · Medio · Fuerte | J · K · L | Num 1 · 2 · 3 | X · Y · B |
| Especial directo | I | Num 5 | A |
| Dash / dash aéreo | O (o doble toque) | Num 6 | RB |
| Agarre | U (o J+K) | Num 4 | LB |
| Corte de Tinta (50) | P (o K+L) | Num 0 | RT |

F11 pantalla completa · Esc pausa · F1 ver hitboxes. En entrenamiento: F2 cambia el rival, F3 reinicia.

El especial directo depende de la dirección: solo = 236, delante = 623, atrás = 214, abajo = super.
Los especiales así pegan un 20 % menos que con el movimiento completo.

## Online

`JUGAR ONLINE` conecta dos PCs directamente, sin servidor. Uno crea la partida y pasa su dirección; el otro se une.
Cada uno juega en su PC con los controles del Jugador 1 o con mando.

- **Por internet** abre solo el puerto UDP 45123 del router (UPnP) y lo cierra al salir.
- **Red local o VPN** no toca el router: sirve en casa o con Radmin VPN, Tailscale, ZeroTier…
- Si tu operador usa CG-NAT nadie puede entrar en tu partida: que la cree tu rival, o usad una VPN.

`Empaquetar.bat` crea `dist/Umbra y Lumen.zip` con todo lo necesario para otro PC con Windows. Los dos necesitáis la
misma versión: si cambias daño, frames o reglas, vuelve a empaquetar y a enviarlo.

El netcode es rollback (`scripts/net/rollback.gd`): solo viajan los botones y cada PC simula el combate. Por eso la lógica
de `scripts/core` no debe usar azar, relojes ni `sin`/`pow`, que podrían dar resultados distintos en cada PC.

## Sistema

Carrera, backdash invencible, doble salto, dash aéreo (también 9-5-6), cadena L > M > H > especial > super,
bloqueo alto/bajo/aéreo, agarres con escape, contragolpes, rebotes de suelo y pared, recuperación aérea,
escalado de daño y Corte de Tinta (cancela cualquier ataque que haya conectado).

## Personajes

- **Sir Aurelio** (luz): shoto equilibrado. Proyectil a toda pantalla, antiaéreo invencible, 1000 de vida.
- **Lord Morvane** (oscuridad): shoto agresivo. Más alcance y daño, carga con armadura y golpes altos que
  avanzan; es más lento, su proyectil no cruza la pantalla y tiene 950 de vida.

## Dónde tocar cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Daño, frames, hitboxes, poses de un personaje | `scripts/characters/aurelio.gd`, `morvane.gd` |
| Animaciones compartidas (correr, saltar, daño…) | `scripts/characters/anims.gd` |
| Dibujo de los personajes | `scripts/view/puppet.gd` |
| Reglas de combate | `scripts/core/fighter.gd`, `match.gd` |
| Teclas | `scripts/core/controls.gd` |
| Stage | `scripts/view/stage.gd` |
| Efectos y proyectiles | `scripts/view/fx.gd` |
| Filtro de película | `shaders/retro_film.gdshader` |
| Conexión y sala online | `scripts/net/online.gd` |
| Sonido y música | `tools/make_audio.py`, o sustituye los `.wav` de `assets/audio` |

La lógica (`scripts/core`) avanza a 60 ticks fijos y no depende de los gráficos; las vistas solo la leen.

## Pruebas

`sh tests/run.sh <ruta a godot>` comprueba reglas, frame data, menús, partidas CPU contra CPU,
rollback con lag y pérdida, y dos procesos del juego conectados entre sí.
`godot --path . res://tests/capture.tscn -- sheet:aurelio <carpeta>` guarda láminas de poses con sus hitboxes.
