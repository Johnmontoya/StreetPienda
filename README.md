# StreetPienda

Juego de peleas 2D para Godot 4.7.2 estable, con 22 luchadores y una arena urbana. Se puede jugar contra la CPU o contra otra persona en el mismo teclado.

## Jugar

Importa `project.godot` en Godot y pulsa **F5** para abrir el menú. Puedes elegir con el ratón o con **↑ / ↓** y **Enter**.

- **Historia** abre la selección. Elige un luchador disponible para los diez combates. El primero es contra Mara y los siguientes priorizan rivales bloqueados sin repetirlos. Pulsa **Enter** tras ganar para avanzar o **R** tras perder para reintentar el combate.
- **VS CPU** permite elegir tu luchador y el rival.
- **Multijugador** permite elegir a ambos luchadores para un duelo en el mismo teclado.

Mara y Nico están disponibles desde el inicio. Después de ganar los diez combates, se reproduce el epílogo del luchador elegido y se desbloquea al azar uno de los luchadores que aún estén bloqueados. Los desbloqueos se guardan en `user://story_progress.cfg`, incluidos los obtenidos en versiones anteriores.

| Acción | J1 | J2 |
| --- | --- | --- |
| Moverse | A / D | ← / → |
| Saltar | W | ↑ |
| Cubrirse | S | ↓ |
| Puño 1 · brazo delantero | F | K |
| Puño 2 · brazo trasero | T | I |
| Patada 1 · pierna delantera | G | L |
| Patada 2 · pierna trasera | Y | P |
| Habilidad especial | H | O |

En la arena, **Esc** pausa o reanuda el combate, **R** reinicia el duelo y **M** o el botón **Menú** te devuelven a la pantalla principal. **F1** abre la selección de VS CPU y **F2** abre la de Multijugador.

Gana quien consiga dos rondas. Si se agotan los 45 segundos de una ronda, gana quien conserve más salud. Si ambos terminan con la misma salud, ninguno suma un punto.

## Controles en pantalla

El HUD está visible en la arena desde que empieza el duelo. Usa la cruceta para moverte a izquierda y derecha, saltar con **↑** y cubrirte con **↓**. Los dos puños, las dos patadas y **Especial** aparecen al lado. En PC puedes usar el ratón o el teclado al ejecutar el juego con **F5**. En un dispositivo táctil, juega en horizontal y usa dos dedos para moverte y atacar al mismo tiempo. En Multijugador, cada luchador tiene sus propios controles.

Los ataques delanteros salen más rápido. Los traseros tienen más alcance y daño, con una recuperación más larga.

Usa **Pausa** para reanudar o reiniciar el duelo y **Menú** para salir. En Historia, **Continuar** abre el siguiente combate tras una victoria y **Reintentar** repite el combate tras una derrota.

## Combos

| Secuencia | J1 | J2 |
| --- | --- | --- |
| Puño 1 → Patada 1 | F → G | K → L |
| Puño 1 → Puño 1 → Patada 1 | F → F → G | K → K → L |
| Patada 1 → Puño 1 → Patada 1 | G → F → G | L → K → L |
| Puño 1 → Puño 2 → Patada 2 | F → T → Y | K → I → P |

Pulsa cada tecla por separado y rápido, apenas salga el golpe anterior. La cadena avanza si ambos luchadores están en el suelo y el golpe conecta. Un bloqueo o un golpe fallido corta la cadena. El contador aparece desde el segundo impacto consecutivo. La CPU también puede encadenar golpes.

## Editar golpes y animaciones

El nodo **Combat** de cada luchador usa los estados **Movement**, **Guard**, **Attack** y **Hurt** de LimboAI. El estado **Attack** ejecuta el puñetazo, la patada y los remates con los recursos asignados a **Moveset** en la raíz del personaje.

1. Para editar un golpe de un solo personaje, duplica `assets/combat/default_moveset.tres` y el recurso del golpe que quieras cambiar. Asigna el nuevo Moveset al luchador y sustituye el golpe en su diccionario **Attacks**.
2. Crea el clip en el `AnimationPlayer` del personaje. Si partes de la biblioteca compartida, crea una copia para ese luchador. Escribe el nombre del clip en **Animation** del recurso del golpe, incluyendo el prefijo de biblioteca si lo tiene.
3. Configura **Startup**, **Active End** y **Duration** en segundos. La ventana de impacto va de Startup a Active End. Duration abarca el golpe completo y su recuperación. El clip se ajusta a esa duración.
4. En **Follow Ups**, asigna el botón `punch`, `rear_punch`, `kick` o `rear_kick` a la clave del siguiente golpe en **Attacks**. El juego ejecuta ese paso si el golpe anterior conectó y ambos luchadores estaban en el suelo.

## Habilidades especiales

- **Mara — Paso veloz.** Se impulsa hacia el rival. La habilidad se recarga en 2.4 segundos.
- **Nico — Guardia firme.** Bloquea frontalmente durante un instante, sin retroceder al bloquear. La habilidad se recarga en 3.2 segundos.

La habilidad se activa en el suelo, entre ataques y cuando el luchador puede actuar. El HUD muestra si está lista, activa o en recarga. La CPU decide cuándo usar la habilidad del personaje que controla.

## Agregar un personaje

1. Duplica una escena de `scenes/characters/`. La raíz usa `fighter.gd` y permite editar el nombre, el color del HUD y las velocidades de movimiento y salto desde el Inspector.
2. Asigna la hoja de sprites en `Visual/Sprite2D`. Ajusta la cuadrícula y el origen para que los pies queden sobre el suelo y el personaje mire hacia la derecha.
3. Si el personaje necesita otros fotogramas o tiempos, duplica `fighter_animations.tres` y asigna la copia a su `AnimationPlayer`. Conserva `idle`, `walk`, `jump`, `guard` y `hurt`. Los clips y tiempos de ataque se configuran en su Moveset.
4. Para probar directamente el personaje, asígnalo a **First Character** o **Second Character** en `scenes/arena.tscn` y ejecuta esa escena con **F6**. Para incorporarlo al menú, añade su ID, nombre y color al final de las listas de `scripts/roster.gd` y guarda su escena con ese ID en `scenes/characters/roster/`. Guarda también su epílogo como `assets/story/<id>.ogv`.

Los 20 rivales iniciales tienen escenas propias con paletas y velocidades distintas. Sus sprites, movimientos y habilidades parten de las escenas de Mara o Nico y se pueden personalizar en cada escena.

Para crear una habilidad, conserva el nodo **Ability** de la plantilla y cambia el script del hijo **Active** por uno que extienda `scripts/abilities/ability_state.gd`. Configura el nombre, la duración y la recarga desde el Inspector. Puedes implementar `_apply(delta)` para el efecto y `should_use(rival, distance)` para que la CPU decida cuándo usarlo. Cada escena usa su propia máquina de LimboAI con los estados **Ready**, **Active** y **Cooldown**.

El proyecto incluye [LimboAI v1.8.1 como GDExtension](https://github.com/limbonaut/limboai/releases/tag/v1.8.1) en `addons/limboai/`. Godot lo carga al importar el proyecto.
