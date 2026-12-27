# Umbra & Lumen

Juego de pelea 2D *airdasher* en Godot 4.8 con estética de cartoon de los años 30 y gama oscura.
Todo el arte se dibuja por código y el audio lo genera un script: no hay recursos de terceros.

**Jugar:** doble clic en `Jugar.bat`. **Editar:** `Jugar.bat editor`, o importa `project.godot` desde Godot.

## Controles

Son los de fábrica: se cambian en **Ajustes > Cambiar controles** (dos teclados y dos mandos) y se guardan solos.

| Acción | Jugador 1 | Jugador 2 | Mando |
|---|---|---|---|
| Moverse / saltar | W A S D (o espacio) | Flechas | Cruceta / stick |
| Ligero · Medio · Fuerte | J · K · L | Num 1 · 2 · 3 | Cuadrado · Triángulo · Círculo (X · Y · B) |
| Único | I | Num 5 | Cruz (A) |
| Dash / dash aéreo | O (o doble toque) | Num 6 | R1 (RB) |
| Agarre | U (o L+M) | Num 4 | L1 (LB) |
| Corte de Tinta (50) | P (o M+H) | Num 0 | R2 (RT) |

F11 pantalla completa · Esc pausa · F1 ver hitboxes. 
En **Ajustes** también están el volumen y la **accesibilidad**: temblor de pantalla, destellos, filtro de película y movimiento.
El juego tiene destellos y parpadeos; se pueden suavizar, pero no eliminar del todo.

## Entrenamiento

**Esc** abre su menú: cambia tu personaje y el rival al momento, y decide cómo se comporta (postura, bloqueo, qué hace al
recuperarse, recuperación aérea, escape de agarres y tinta). Las opciones se guardan.

| Tecla | Función |
|---|---|
| F1 / F2 | Cajas de golpe / postura del rival |
| F3 | Reiniciar. Con izquierda o derecha pulsada, en esa esquina; con abajo, en el centro. En el mando, **L2** |
| F4 / F5 | Grabar al rival (lo manejas tú, desde tu primer botón) / reproducirlo. Con izquierda o derecha, F4 cambia entre los cuatro huecos; **Esc > Grabaciones del rival** decide cuáles salen y si es en bucle, al levantarse o tras bloquear. En el mando, **Select** y **R3**. Los tres se cambian en Ajustes > Cambiar controles > Mando |
| F6 / F7 | Congelar / avanzar un frame |

Barra de frames: verde inicio, rojo activo, azul recuperación, amarillo golpeado, gris bloqueando, morado en el suelo.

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

Carrera, backdash invencible, doble salto, supersalto (abajo y arriba; sin doble salto), dash aéreo (también 9-5-6), cadena L > M > H > especial > super,
bloqueo alto/bajo/aéreo, agarres con escape, contragolpes, rebotes de suelo y pared, recuperación aérea,
escalado de daño y Corte de Tinta (cancela cualquier ataque que haya conectado).

## Personajes

El botón **Único** es una mecánica propia de cada uno.

- **Sir Aurelio** (luz, 1000 de vida): shoto equilibrado. Proyectil a toda pantalla y antiaéreo invencible.
  *Único, Égida del Alba:* desvía golpes y proyectiles; los agarres la vencen.
- **Lord Morvane** (oscuridad, 950): shoto agresivo. Más alcance y daño, carga con armadura y golpes altos que avanzan.
  *Único, Hambre de Sombra:* paga 50 de vida y durante 7 s pega un 20 % más y roba vida.
- **Tío Salitre** (agua, 1050): grappler pescador. Red que atrapa para seguir el combo, anzuelo que trae al rival,
  latigazos de caña y agarres de comando. *Único, Charco:* encharca el suelo; quien lo pisa anda despacio y no
  puede correr. Pulsado otra vez, se zambulle y sale en géiser por el charco.
- **Miss Voltia** (electricidad, 880): rushdown retrofuturista. La más rápida en todo, con dos dashes aéreos, y la más frágil.
  Atraviesa al rival, cae en picado y rebota. *Único, Destello:* gasta una carga de velocidad para cortar cualquier golpe
  conectado o fallado; tiene tres, y correr las recarga antes.
- **Gran Toki** (tierra, 1100): coloso de piedra inspirado en los moái de Rapa Nui. El más lento y duro. Mantener M, H,
  Único o el botón de un especial **carga** el golpe: hay tres versiones de cada uno, con propiedades distintas.
  *Único, Piel de Roca:* se cubre con 1, 2 o 3 placas según la carga; cada una absorbe un golpe. Los agarres las ignoran
  y los golpes más fuertes las arrancan todas.
- **Fray Osario** (muertos, 1000): encapuchado que arrastra cadenas. Setplay: derriba, siembra muertos y ataca con ellos.
  *Abrazo de la Fosa (214):* un cadáver sujeta los tobillos del rival al levantarse; no puede saltar ni correr y debe
  cubrirse mientras Osario elige entre alto y bajo. Sin derribo previo solo muerde dos veces.
  *Único, ¡Obedeced!:* lanza a los muertos que haya fuera. Sin muertos, la cadena arrastra al rival.
- **Monsieur Flambé** (fuego, 980): trapecista. Dos saltos en el aire y golpes aéreos que se cancelan entre sí; en tierra es
  del montón. *Único, Trapecio:* se balancea en lo alto y suelta desde ahí cualquier golpe, salto o dash (uno por salto).
  *Aro de Fuego (214):* si lo atraviesa por el aire sale disparado en llamas. Y si es su
  llamarada (236) la que cruza el aro, sale convertida en un fénix (`through` en su ficha). Su fuego quema, pero no remata.
- **Sensei Kaze** (pétalos, 900): karateka de fundamentos, sin proyectiles. *Kime:* 5M, 2M, 6M, 5H y 3H pegan más si
  conectan con la punta (`tip` en su ficha). *Único, Harai-uke:* un parry; U desvía altos y medios y 2U los bajos
  (`parry_guard`), y el siguiente golpe lleva Kime a cualquier distancia (`riposte`). 214 es una ráfaga de puños, 214 en el
  aire un talón que cae, y 236M y 236H atraviesan proyectiles (`pierce`).
- **Madame Filomena y Don Astilla** (hilos, 1000): ventrílocua con un segundo cuerpo (`scripts/core/doll.gd`, dibujado por
  `scripts/view/doll_view.gd`). *Único:* mantenido, le pasa golpes y direcciones al muñeco; un toque lo planta o lo llama.
  214 lo lanza y 236 tira de los hilos (`wire`) contra quien esté entre los dos. Si lo rompen tarda 7 s en volver y ella
  pega menos. El rival se cubre siempre respecto a Filomena, y bloquear a un cuerpo protege un instante del otro.
- **Doña Fortuna** (960): roba cartas que cambian su próximo golpe (`Fighter.card`, `HitData.with_card`), tira dados y suelta una tragaperras. La suerte (`Fighter.roll`) es determinista.
- **Señorita Misiva** (papel, 950): pelea de lejos. Cartas que vuelven (`turn` en su proyectil), paquetes que se abren al acercarse (`trip`, `shut`) y su perro, que nace detrás del rival (`behind`) y corre hacia ella.
- **El Proyeccionista** (jefe del Arcade, 760 + 880): `CharacterData.second` es su segundo acto y `Match.boss` activa el cambio.

Para hacer cargable un golpe: `hold` en `move.gd` y las versiones `id+` e `id++` (ver `_tiers` en `toki.gd`).

## Dónde tocar cada cosa

| Quiero cambiar… | Archivo |
|---|---|
| Daño, frames, hitboxes, poses de un personaje | `scripts/characters/aurelio.gd`, `morvane.gd`, `salitre.gd`, `voltia.gd`, `toki.gd`, `osario.gd`, `flambe.gd`, `kaze.gd`, `filomena.gd`, `fortuna.gd`, `misiva.gd`, `proyeccionista.gd` |
| Animaciones compartidas (correr, saltar, daño…) | `scripts/characters/anims.gd` |
| Dibujo de los personajes | `scripts/view/puppet.gd` |
| Reglas de combate | `scripts/core/fighter.gd`, `match.gd` |
| Controles de fábrica | `scripts/core/controls.gd` |
| Modo entrenamiento | `scripts/core/training.gd`, `scripts/ui/training_hud.gd` |
| Diálogos y frases | `scripts/characters/voces.gd` |
| Victoria, burla y gestos | `scripts/characters/gestos.gd` |
| Entradas al combate | `scripts/view/entrance.gd` |
| Encuentros especiales | `scripts/characters/encuentros.gd` (textos), `scripts/view/encuentro.gd` (escenas) y `scripts/view/atrezo.gd` (decorado) |
| Pantalla de escenarios | `scripts/ui/menu.gd` y la miniatura en `scripts/ui/preview.gd` |
| Tutorial | `scripts/core/ensayo.gd` (lecciones) y `scripts/ui/ensayo_hud.gd` |
| Periódico | `scripts/characters/prensa.gd` (textos), `scripts/core/cronica.gd` (datos) y `scripts/ui/periodico.gd` |
| Torre infinita | `scripts/core/torre.gd` (mejoras y dificultad), `scripts/core/rellano.gd` (los tratos entre pisos), `scripts/ui/torre_ui.gd` y `scripts/ui/iconos.gd` |
| Hemeroteca e historias | `scripts/core/hemeroteca.gd` y `scripts/characters/historias.gd` (las 36 escenas) |
| El Reparto (trasfondo de cada luchador) | `scripts/characters/fichas.gd` (textos) y `scripts/ui/fichas_ui.gd` |
| Trofeos y repeticiones | `scripts/core/trofeos.gd`, `scripts/core/grabacion.gd` y `scripts/ui/replay_hud.gd` |
| Modo Caos | `scripts/core/caos.gd` (reglas) y `scripts/ui/ruleta.gd` (ruleta y dibujos) |
| Arcade | `scripts/core/arcade.gd` (recorrido), `scripts/characters/proyeccionista.gd` (jefe), `scripts/characters/finales.gd` (textos) y `scripts/view/stages/cine.gd` |
| Retos de combos | `scripts/core/trials.gd` (la lista), `trial.gd` (el seguimiento), `demos.gd` (generado) y `scripts/ui/trial_hud.gd` |
| Colores | `scripts/characters/paletas.gd` |
| Música | `tools/make_music.py`; el tempo se repite en `Sfx.BPM` |
| Escenarios | `scripts/view/stages/` (uno por archivo) y la base común en `scripts/view/stage.gd`, con lo que sienten del combate |
| Efectos y proyectiles | `scripts/view/fx.gd` |
| Filtro de película | `shaders/retro_film.gdshader` |
| Conexión y sala online | `scripts/net/online.gd` |
| Sonido y música | `tools/make_audio.py`, o sustituye los `.wav` de `assets/audio` |

La lógica (`scripts/core`) avanza a 60 ticks fijos y no depende de los gráficos; las vistas solo la leen.

## Pruebas

`sh tests/run.sh <ruta a godot>` comprueba reglas, frame data, menús, partidas CPU contra CPU,
rollback con lag y pérdida, y dos procesos del juego conectados entre sí.
`godot --path . res://tests/capture.tscn -- sheet:aurelio <carpeta>` guarda láminas de poses con sus hitboxes.
