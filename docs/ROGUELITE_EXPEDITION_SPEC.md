# ASTEROID SURVIVOR — Especificación de expediciones roguelite

**Versión:** 1.0  
**Estado:** dirección de producto aprobada; implementación incremental pendiente  
**Motor:** Godot 4.3  
**Plataforma:** Android ARM64, horizontal  
**Rama de trabajo:** development/roguelite-expedition-design

## 1. Decisión de producto

Asteroid Survivor será un juego single-player de supervivencia espacial con estructura roguelite de expediciones independientes.

Cada expedición empieza con un asteroide básico. Durante esa partida se obtiene masa, recursos y mejoras temporales. Al destruirse el asteroide, la expedición termina. El jugador conserva únicamente el progreso permanente expresamente definido: récords, descubrimientos, hitos y desbloqueos. No conserva la masa ni las mejoras temporales de una expedición fallida.

El juego será offline-first. El progreso se guarda localmente en el dispositivo.

## 2. Fantasía y objetivo del jugador

El jugador es un fragmento de un cuerpo celeste destruido. Debe sobrevivir, absorber materia y evolucionar hasta convertirse en un protoplaneta. La meta de una expedición no es solamente conseguir una puntuación alta: es completar objetivos, descubrir materiales, alcanzar hitos evolutivos y decidir cuánto riesgo asumir.

La primera región jugable será el Cinturón exterior. Las demás regiones quedan bloqueadas hasta que el bucle de expedición esté probado.

## 3. Estructura de una expedición

1. **Preparación:** pantalla de expedición con región disponible, récord y objetivo principal.
2. **Inicio:** masa e integridad iniciales; sin mejoras temporales heredadas.
3. **Supervivencia:** explorar, absorber fragmentos, evitar impactos y cumplir objetivos.
4. **Hitos:** al alcanzar umbrales de masa/experiencia, elegir una mejora temporal entre opciones.
5. **Eventos:** el director activa eventos anunciados y con duración limitada, no de forma arbitraria.
6. **Final:** la expedición termina por destrucción o por completar un objetivo final que se incorpore en una versión posterior.
7. **Informe:** resumen de duración, masa máxima, materiales, hitos, objetivos y descubrimientos.
8. **Persistencia:** actualizar récords y desbloqueos permanentes de forma segura e idempotente.

No implementar retirada voluntaria ni victoria final en el primer lote funcional. Primero validar muerte, informe y persistencia.

## 4. Qué se conserva y qué se reinicia

| Dato | Entre expediciones | Regla |
|---|---|---|
| Masa del asteroide | No | Vuelve a masa inicial |
| Integridad | No | Vuelve al valor inicial |
| Mejoras elegidas en la partida | No | Son temporales |
| Fragmentos y recursos de la partida | No | Se reinician |
| Récord de masa/puntuación | Sí | Solo se actualiza si supera el anterior |
| Tiempo máximo sobrevivido | Sí | Récord local |
| Materiales descubiertos | Sí | Registro único por material |
| Objetivos permanentes completados | Sí | Desbloquean contenido |
| Regiones desbloqueadas | Sí | Se habilitan mediante hitos definidos |
| Ajustes gráficos/controles | Sí | No forman parte de la partida |

El guardado debe ser versionado, tolerante a campos ausentes y no destructivo. Un error de escritura no debe borrar un progreso anterior válido.

## 5. Objetivos: primera versión

Los objetivos deben ser comprensibles, medibles y compatibles con la mecánica existente.

### Objetivo principal inicial
**Recolector de materia:** absorber 20 fragmentos durante la expedición.

- El contador aumenta únicamente al completar una absorción válida.
- La UI muestra progreso numérico y barra.
- Al completar, registra el hito y otorga una recompensa de expedición pequeña y explícita.
- La recompensa inicial puede ser una elección de mejora temporal; no crear una moneda permanente todavía.

### Objetivos secundarios rotativos
Elegir uno al inicio de cada expedición a partir de una lista controlada:
- Absorber 8 fragmentos de silicato.
- Absorber 3 fragmentos metálicos.
- Sobrevivir 120 segundos.
- Alcanzar masa 3.0.
- Terminar la expedición habiendo absorbido al menos 2 materiales distintos.

La selección debe ser determinista cuando se provea una semilla para pruebas. Evitar seleccionar un objetivo imposible para el estado actual del juego.

### Reglas
- El objetivo principal no cambia durante una partida.
- El secundario se elige una sola vez al inicio.
- Los objetivos no pueden otorgar progreso duplicado por una misma absorción.
- La finalización se registra una sola vez.
- Los objetivos no deben pausar ni interrumpir el movimiento.

## 6. Progresión temporal dentro de la expedición

En el primer prototipo, usar hitos simples y no un árbol completo:
- Hito A: masa 2.5.
- Hito B: masa 6.0.
- Hito C: masa 14.0.

Al alcanzar cada hito, ofrecer una elección de dos mejoras temporales. Las primeras mejoras candidatas:
- **Blindaje mineral:** reduce daño de colisión.
- **Atracción:** aumenta moderadamente el radio/velocidad de absorción.
- **Impulso:** aumenta aceleración o mejora frenado.
- **Núcleo estable:** recupera una cantidad pequeña de integridad una sola vez.

No implementar aún habilidades activas, ramas completas, rerolls ni sinergias complejas. Cada mejora debe tener un efecto real, verificable y una descripción fiel a su implementación.

## 7. Amenazas y eventos

La dificultad debe crecer de forma legible y gradual. No generar amenazas encima del jugador ni forzar daño inevitable.

Primeros eventos candidatos, posteriores al sistema de objetivos:
- Lluvia de fragmentos: aumenta temporalmente la cantidad de recursos y el riesgo de colisión.
- Cometa: trayectoria anunciada que cruza el sector.
- Anomalía gravitacional: altera suavemente las trayectorias dentro de un área visible.

Cada evento debe tener aviso, duración, efecto y cierre visual. El director de eventos debe respetar un tiempo mínimo entre eventos y un límite de entidades.

## 8. Informe de expedición

Al terminar, mostrar:
- duración de la expedición;
- masa final y masa máxima;
- puntuación;
- fragmentos absorbidos;
- materiales recogidos;
- etapa evolutiva alcanzada;
- objetivos completados;
- descubrimientos nuevos;
- récords superados.

La pantalla debe diferenciar claramente **progreso de esta expedición** y **progreso permanente**. El reinicio requiere una acción clara; no debe ocurrir por un toque accidental.

## 9. Persistencia local

Usar un archivo local versionado (por ejemplo, ConfigFile inicialmente, o un SaveManager dedicado si la complejidad crece). No añadir servicios online ni dependencias externas.

Datos mínimos:
- `schema_version`;
- récord de puntuación y masa;
- récord de duración;
- lista/set de materiales descubiertos;
- lista de objetivos permanentes completados;
- regiones desbloqueadas.

Reglas de seguridad:
- validar tipos y rangos al cargar;
- completar valores por defecto para campos ausentes;
- ignorar campos desconocidos;
- no reemplazar un archivo válido por datos incompletos;
- guardar al finalizar una expedición, no en cada frame;
- usar escritura atómica o archivo temporal cuando sea viable;
- probar carga de archivo inexistente, archivo válido y archivo corrupto.

## 10. UX y HUD

Durante la partida:
- masa y etapa;
- integridad;
- objetivo principal con progreso;
- objetivo secundario con progreso;
- indicador de evento cuando exista;
- pausa accesible;
- controles táctiles actuales preservados.

No llenar la pantalla con cinco recursos numéricos. Mostrar el recurso relacionado con el objetivo y dejar el resto para el informe.

Pantallas previstas:
- menú principal;
- preparación/inicio de expedición;
- partida;
- selección de mejora;
- pausa;
- informe de expedición;
- ajustes;
- registro de descubrimientos.

## 11. Plan de implementación incremental

### Lote 0 — Seguridad y especificación
- Mantener rama separada.
- No tocar `main`.
- Confirmar CI del estado base.
- Preservar el comportamiento actual y sus smoke tests.

### Lote 1 — Ciclo real de expedición
- Introducir estado explícito de expedición.
- Registrar causa de derrota.
- Crear informe con estadísticas existentes.
- Reinicio solo después de confirmar el informe.
- Todavía sin mejoras ni eventos.

### Lote 2 — Objetivos
- Objetivo principal y secundario.
- Contadores de absorción/material/tiempo/masa.
- Presentación compacta en HUD.
- Pruebas de progreso exacto, finalización única y reinicio.

### Lote 3 — Guardado permanente
- Récords y descubrimientos.
- Archivo versionado y tolerante a corrupción.
- Pruebas de carga/guardado y no pérdida de progreso.

### Lote 4 — Mejoras temporales
- Selección en hitos.
- Efectos reales sobre estadísticas.
- Pruebas de acumulación, límites y reinicio entre expediciones.

### Lote 5 — Eventos y amenazas
- Director con límites y temporizadores.
- Avisos visuales.
- Balance gradual y pruebas de rendimiento.

### Lote 6 — Contenido
- Regiones adicionales.
- Compendio.
- Encuentros especiales y objetivos de largo plazo.

## 12. Criterios de aceptación del primer lanzamiento roguelite

1. Una expedición empieza siempre con estado limpio.
2. La muerte termina la partida y conserva la causa.
3. El informe muestra estadísticas coherentes con la partida.
4. El jugador debe confirmar el reinicio desde el informe.
5. Récords y descubrimientos sobreviven al cierre/reapertura de la app.
6. La masa y las mejoras temporales no pasan a la siguiente expedición.
7. Los objetivos no cuentan eventos dos veces.
8. La UI permanece anclada a pantalla y los controles multitáctiles siguen funcionando.
9. Los smoke tests cubren el ciclo completo.
10. Android ARM64 compila y se valida en el dispositivo de referencia.
11. No se afirma optimización de rendimiento sin mediciones reales.

## 13. Fuera de alcance por ahora

- Multijugador y servidores.
- Mundo persistente online.
- Compras, anuncios o monetización.
- Árbol completo de habilidades.
- Cinco regiones desde el primer lanzamiento.
- Jefes complejos y simulación gravitatoria N-cuerpos.
- Narrativa extensa o cinemáticas.

**Principio:** primero cerrar una expedición satisfactoria de principio a fin; después sumar variedad. Cada lote debe compilar, pasar pruebas automatizadas y preservar lo que ya funciona.
