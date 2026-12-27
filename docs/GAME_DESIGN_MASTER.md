# ASTEROID SURVIVOR — Documento maestro de diseño (GDD)

**Versión:** 1.0  
**Estado:** visión aprobada; especificación para prototipo evolutivo  
**Motor:** Godot 4.3  
**Plataforma inicial:** Android ARM64, horizontal  
**Rama:** development/stability-first-pass

## 1. Visión del producto

**High concept:** juego de supervivencia, exploración y evolución espacial. El jugador controla un asteroide (no una nave), comienza como un fragmento vulnerable, recolecta materia, crece, desarrolla capacidades y explora regiones cada vez más peligrosas.

**Promesa:** “Cada fragmento que absorbo cambia mi cuerpo y mis posibilidades. El universo es hermoso, hostil y está vivo; mi historia se ve en el asteroide que construyo”.

La fantasía es pasar de ser una roca insignificante a un cuerpo celeste dominante, manteniendo vulnerabilidad, descubrimiento y decisiones tácticas.

### Pilares no negociables
1. **Crecimiento tangible:** la masa produce cambios visibles y funcionales.
2. **Supervivencia con decisiones:** crecer ofrece poder, pero modifica inercia, maniobrabilidad, exposición y amenazas.
3. **Exploración con propósito:** cada región ofrece recursos, riesgos, secretos y reglas propias.
4. **Evolución elegible:** varias configuraciones viables, sin una mejora obligatoria.
5. **Lectura clara:** el jugador entiende qué puede absorber, qué lo amenaza y por qué recibió daño.
6. **Rendimiento móvil primero:** calidad escalable; el juego no depende de efectos costosos.
7. **Juego justo y autónomo:** single-player y offline en la primera versión, sin monetización que afecte el equilibrio.

### Público y experiencia objetivo
- Jugadores casuales y de acción/supervivencia que disfrutan la progresión visible.
- Sesiones de 5–15 minutos, con posibilidad de expediciones largas.
- Controles simples; profundidad a través de inercia, tamaño, gravedad y mejoras.
- Dificultad gradual: los primeros minutos enseñan sin castigar excesivamente.

### Límites de identidad
- El protagonista es siempre el asteroide. No volver a una nave como personaje principal.
- El disparo automático del prototipo deja de ser el bucle central. Las habilidades ofensivas futuras serán poderes del cuerpo (pulso, fragmentación, onda gravitatoria), no un bláster.
- No prometer mundo infinito real: usar sectores generados proceduralmente y límites técnicos controlados.
- No añadir sistemas complejos antes de demostrar que mover, recolectar, crecer y sobrevivir es divertido.

## 2. Formato, cámara y mundo

**Formato elegido:** 2D cenital con presentación 2.5D, sobre Godot Compatibility. La profundidad se comunica mediante paralaje, iluminación dibujada, sombras suaves opcionales, capas de estrellas, escala, partículas y composición. No introducir una escena 3D completa en el MVP.

Motivos: reutiliza la base 2D, reduce riesgo, facilita controles táctiles y rendimiento Android, y permite elevar la calidad con arte y composición. Se podrá reevaluar 2.5D/3D cuando exista una mecánica central sólida.

- Cámara sigue al jugador con suavizado y anticipación moderada según velocidad.
- El mundo se desplaza bajo el jugador; no confinarlo a una pantalla fija.
- Sectores conectados. En MVP se simula un sector local con reciclado de objetos fuera de rango.
- HUD anclado a pantalla; entidades en coordenadas de mundo.
- Zoom sutil por etapa de masa, con límites para preservar legibilidad.

## 3. Bucle de juego

### Bucle de 30–90 segundos
1. Leer el entorno: recursos, amenazas y rutas.
2. Orientar el asteroide y acelerar con inercia.
3. Aproximarse a fragmentos que el tamaño actual permite absorber.
4. Recoger materia y evitar colisiones perjudiciales.
5. Convertir recursos en masa, experiencia o mejoras.
6. Reposicionarse y decidir si explorar más o buscar una zona segura.

### Bucle de expedición
Comenzar con masa baja; explorar un sector; reunir recursos; desbloquear mejoras durante la expedición; encontrar puntos de interés y riesgos crecientes; morir, retirarse o completar un objetivo; conservar descubrimientos y desbloqueos permanentes limitados, pero no toda la masa de una partida fallida.

El éxito se mide por crecimiento, etapas alcanzadas, sectores descubiertos, objetivos completados, recursos raros y supervivencia.

## 4. Movimiento y control

Movimiento con **aceleración, velocidad e inercia**, no desplazamiento instantáneo. El jugador ejerce impulsos de control ficticios/energéticos que se explican como capacidad evolutiva.

Variables a balancear: aceleración base, velocidad máxima, arrastre espacial, frenado, orientación visual e impulso breve con enfriamiento futuro.

La masa influye en el manejo, pero nunca debe volverlo frustrante. Cada aumento de masa puede compensarse con mejoras o mayor potencia de impulso.

### Android
- Predeterminado: joystick virtual izquierdo para dirección/aceleración y botón derecho contextual para habilidad activa.
- Alternativa: arrastrar para indicar dirección y mantener para acelerar.
- Zona muerta configurable, botones grandes, pausa accesible y sin exigir multitáctil preciso.
- Escritorio: WASD/flechas, espacio para habilidad, Escape para pausa.

El asteroide se mueve en 360 grados. Al soltar el control, la inercia continúa. El frenado debe ser posible y legible. Colisiones producen respuesta visual, sonora y física breve.

## 5. Masa, tamaño y absorción

La masa es el valor primario de crecimiento. Radio visual y de colisión derivan de masa mediante curva sublineal para evitar crecimiento descontrolado.

Valores iniciales solo para prototipo:
- Masa inicial: 1.0 unidad normalizada.
- Radio inicial: 18–22 unidades de mundo.
- Radio aproximado proporcional a raíz cuadrada de masa, con límites por etapa.
- La escala se interpola suavemente.

No fijar valores finales hasta probar ritmo y legibilidad en dispositivo.

### Compatibilidad
- Fragmento claramente menor: absorbible.
- Tamaño similar: disputa/colisión; no absorción automática sin decisión.
- Fragmento mayor: amenaza o recurso bloqueado hasta evolucionar.
- Color, icono y contorno comunican el resultado antes del contacto.
- Diferencia de masa y material determinan el aporte.

### Proceso
1. Entrar en radio de atracción o contacto controlado.
2. El fragmento se aproxima mediante curva de atracción.
3. Efecto de incorporación al cuerpo.
4. Acreditar masa, material y progreso.
5. Cambiar escala y detalle gradualmente.
6. Mostrar feedback discreto sin interrumpir el movimiento.

El radio de atracción depende de mejoras, masa y energía; no debe aspirar toda la pantalla desde el comienzo.

### Fragmentos desprendidos
Impactos fuertes pueden desprender una fracción de masa. El jugador puede recuperarla si sobrevive. No perder grandes cantidades por una colisión aislada. El desprendimiento debe ser anticipable y proporcional al daño.

## 6. Materiales y economía

| Material | Rol | Uso |
|---|---|---|
| Silicato | Común | masa, resistencia base, mejoras generales |
| Metal | Poco común | densidad, armadura, resistencia |
| Hielo | Común en sectores fríos | energía/estabilidad térmica y atracción |
| Cristal | Raro | desbloqueos y mutaciones especiales |
| Materia exótica | Muy rara, posterior | evoluciones avanzadas |

Cada material tendrá identidad visual, partículas y símbolo; no depender solo del color.

La masa recolectada no es moneda permanente. Recursos de expedición se usan para mejoras temporales. Descubrimientos permanentes se desbloquean con objetivos, no con farmeo ilimitado. Sin tienda de dinero real en MVP. HUD muestra masa y como máximo 2–3 recursos relevantes.

## 7. Evolución y builds

Cuatro ramas:
1. **Resistencia:** armadura, integridad, reducción de daño y recuperación.
2. **Atracción:** radio, velocidad de absorción y recolección.
3. **Impulso:** aceleración, maniobrabilidad, frenado y ráfaga.
4. **Gravedad:** control de fragmentos, perturbación de enemigos y efectos de área.

Cada rama tendrá mejoras comunes, nodos especializados y algunas elecciones excluyentes. No implementar el árbol completo en el primer prototipo.

Reglas:
- Cada mejora resuelve una necesidad y tiene coste/oportunidad.
- Ninguna mejora es obligatoria.
- Limitar multiplicadores; preferir curvas y rendimientos decrecientes.
- Permitir experimentar con builds durante expediciones.
- Describir efectos reales en lenguaje simple.

Habilidades activas posteriores: pulso gravitatorio, atracción concentrada, impulso y fragmentación defensiva (a costa de masa).

## 8. Etapas visuales

| Etapa | Fantasía | Cambio |
|---|---|---|
| 1. Fragmento | Vulnerable | silueta pequeña, pocos cráteres |
| 2. Asteroide joven | Estable | más facetas y detalles |
| 3. Asteroide maduro | Poderoso | cráteres y minerales incrustados |
| 4. Asteroide gigante | Dominante | fragmentos menores orbitan, estela sutil |
| 5. Protoplaneta | Excepcional | anillos/debris, campo gravitatorio visual |

El aspecto se construye por capas: silueta, cráteres, vetas, grietas/daño, fragmentos orbitales y efectos. Variación procedural limitada y determinista por semilla.

## 9. Ecosistema e IA

Tipos:
- Fragmentos: recursos pasivos.
- Asteroides neutrales: deriva, colisionan y pueden fragmentarse.
- Recolectores rivales: buscan recursos y evitan amenazas.
- Depredadores: atacan si el jugador entra en rango o su masa es inferior.
- Colosos: encuentros de alto riesgo, no amenazas omnipresentes.
- Cometas: cuerpos rápidos que cruzan rutas y dejan recursos.
- Anomalías: eventos ambientales.

IA por estados: deriva/patrulla, buscar recurso, aproximarse, competir/absorber, huir, atacar/embestir y recuperarse. Actualización escalonada según distancia e importancia; simulación simplificada fuera de cámara.

Reglas de justicia: no generar depredadores encima del jugador; anticipar ataques; comunicar diferencia de tamaño; permitir rutas de escape; no hacer obligatorio cada combate.

## 10. Regiones y exploración

| Región | Identidad | Recursos | Riesgos |
|---|---|---|---|
| Cinturón exterior | Tutorial y primera expedición | silicato, metal | colisiones, rivales pequeños |
| Campos helados | Azul, hielo y baja visibilidad | hielo, cristales | frío, cometas |
| Nube metálica | Alta densidad | metal | fragmentos rápidos |
| Nebulosa radiante | Color y anomalías | cristales | pulsos energéticos |
| Límite gravitacional | Escala y tensión | materia exótica | pozos gravitatorios |

Solo el Cinturón exterior está en MVP. Las demás regiones se construyen cuando la mecánica central sea sólida.

Descubrimiento mediante señales visuales, puntos de interés y eventos. Cada región introduce una regla nueva, no solo un fondo. Compendio simple. Para MVP, gravedad local simplificada con una o dos fuentes; no simular N-cuerpos completos. Limitar fuerzas para evitar inestabilidad.

## 11. Daño, riesgo y derrota

Integridad representa condición estructural, separada de masa. Choques con cuerpos mayores, velocidades relativas altas o zonas peligrosas causan daño. Impactos leves producen pérdida mínima o aturdimiento; graves pueden desprender masa. Feedback con flash de material, vibración opcional, partículas y sonido. La derrota explica causa y ofrece resumen de expedición. Conservar progresión permanente según reglas transparentes. Evitar reinicio instantáneo accidental.

## 12. Modos y progresión

**MVP:** Expedición de supervivencia en una región inicial, con crecimiento, recolección, rivales básicos, daño y resumen.

Después: expediciones con objetivos, desafíos locales sin servidor, regiones desbloqueables, compendio, modo libre con peligros ajustables y encuentros con colosos.

Multijugador, mundo persistente online y economía live-service quedan fuera del alcance inicial. No prometerlos.

## 13. Interfaz y UX

HUD: masa y etapa, integridad, progreso al siguiente hito, recurso destacado, pausa e indicadores contextuales de amenaza/absorción.

Pantallas: título; nueva expedición/continuar; selección de región; partida; evolución; pausa; resumen; ajustes; compendio.

Reglas: una acción primaria clara; tipografía legible; contraste; tutorial contextual y breve; pausa real que detenga simulación, timers y spawners; confirmar abandono/acciones destructivas.

## 14. Arte, animación y audio

Dirección artística: ciencia ficción espacial atmosférica, materiales rocosos creíbles con estilización moderada, siluetas irregulares, paleta azul profundo/grises/acento mineral y contraste claro entre jugador, recursos, amenazas y fondo.

Orden de activos:
1. Asteroide protagonista con 4–5 capas/variantes de crecimiento.
2. Fragmentos de silicato, metal, hielo y cristal.
3. Absorción, impacto, desprendimiento y evolución.
4. Capas de fondo/paralaje del Cinturón exterior.
5. Asteroides neutrales y rivales.
6. HUD e iconografía.
7. Música y efectos.

Política: preferir arte original o packs con licencia verificada. Inspeccionar archivos reales, licencia, dimensiones, formato, pivote, animaciones, tamaño y compatibilidad. Registrar fuente/licencia en docs/ASSET_AUDIT.md. No integrar packs completos por comodidad.

Audio: ambiente espacial sutil; sonidos diferenciados de absorción, impacto, amenaza, evolución y UI; música dinámica cuando haya contenido suficiente; controles separados para música, efectos y ambiente. El juego debe ser comprensible sin audio.

## 15. Accesibilidad

- Tamaño de controles configurable.
- Joystick o arrastre.
- Vibración configurable.
- Reducir flashes, partículas y cámara temblorosa.
- Señales visuales además de color.
- Pausa accesible en todo momento.
- No exigir precisión extrema ni sesiones largas.

## 16. Rendimiento Android

Dispositivo de referencia: Moto G71, Android ARM64. Objetivos a validar en hardware real:
- 60 FPS en perfil equilibrado como objetivo; 30 FPS estables como opción de ahorro.
- Low reduce entidades, partículas, capas y efectos.
- Pooling de fragmentos/efectos.
- Límite explícito de entidades activas.
- Colisiones simples y capas controladas.
- IA/física escalonadas por distancia.
- Culling fuera de cámara.
- Evitar asignaciones masivas por frame, shaders pesados y transparencias grandes.
- Medir CPU, GPU, memoria, temperatura y estabilidad en sesiones de 10–20 minutos.

Perfiles: Low (mínimos efectos), Medium (paralaje y partículas moderadas), High (detalle y efectos completos dentro del presupuesto), Ultra (solo si el dispositivo lo sostiene), Custom. No prometer FPS hasta benchmarks.

## 17. Arquitectura técnica objetivo

La base actual concentra el juego en scripts/game.gd y dibujo manual. Separar responsabilidades gradualmente, sin reescritura masiva.

Estructura objetivo:
- scenes/game: world, player_asteroid, resource_fragment, ai_asteroid.
- scenes/ui: HUD, pause_menu, evolution_panel.
- scripts/game: game_controller, world_controller, spawn_director.
- scripts/player: asteroid_player, mass_component, absorption_component, damage_component.
- scripts/entities: resource_fragment, asteroid_agent, asteroid_ai.
- scripts/systems: gravity_system, progression_system, save_manager, performance_manager.
- scripts/ui: game_hud, evolution_menu.

Reglas:
- Escenas para entidades con nodos/señales/física; no un Node por partícula trivial.
- Datos de materiales/mejoras tipados, no diccionarios mágicos dispersos.
- Una fuente de verdad para masa, integridad, recursos y progreso.
- Separar simulación y presentación.
- Aleatoriedad con semilla reproducible para tests.
- Usar delta y limitar fuerzas/velocidades.
- Señales para comunicar cambios sin acoplar sistemas.
- Guardado versionado y tolerante a campos nuevos.
- No migraciones destructivas.
- Mantener SettingsManager y perfiles funcionales.

## 18. Hitos de producción

**Hito 0 — Diseño y seguridad:** documentación, inventario técnico, tests actuales preservados, rama confirmada.

**Hito 1 — Núcleo jugable:** asteroide protagonista; cámara; movimiento inercial; controles táctiles; fragmentos absorbibles; masa/radio; HUD mínimo; sector procedural limitado; derrota/reinicio; smoke tests.

**Hito 2 — Supervivencia:** daño por velocidad relativa/tamaño; desprendimiento y recuperación; asteroides neutrales y rival simple; director de encuentros; balance de primeros 5–10 minutos.

**Hito 3 — Evolución:** materiales diferenciados; primera selección de mejoras; cambios visuales por masa; fragmentos orbitales limitados; guardado de desbloqueos.

**Hito 4 — Exploración:** puntos de interés; segunda región; gravedad ambiental; eventos y objetivos; compendio.

**Hito 5 — Pulido:** arte/audio auditado; UX; accesibilidad; perfilado Android; estabilidad y export ARM64.

## 19. Criterios de aceptación del primer núcleo

El Hito 1 no termina hasta que:
1. El protagonista es un asteroide, sin nave ni disparo automático.
2. Movimiento 360° con aceleración e inercia.
3. Cámara sigue sin saltos.
4. Control táctil usable con un pulgar.
5. Fragmentos menores se absorben con feedback.
6. Fragmentos iguales/mayores no se absorben por error.
7. Masa y radio visual/collider cambian suavemente y permanecen sincronizados.
8. Objetos fuera de rango se limpian/reciclan.
9. Partida termina y reinicia correctamente.
10. Pausa congela simulación.
11. Smoke tests cubren movimiento, absorción, masa, daño, reinicio y ajustes.
12. CI importa recursos, parsea scripts y ejecuta tests sin errores.
13. Android ARM64 exporta un APK válido.
14. No se afirma rendimiento real sin prueba en Moto G71.

## 20. Riesgos y decisiones aplazadas

| Riesgo | Mitigación |
|---|---|
| Crecimiento vuelve al jugador inmanejable | curva masa/radio y compensación de movilidad |
| Recolección aburrida | rutas, riesgos, recursos y atracción limitada |
| Pantalla saturada | límite de entidades y director |
| Rendimiento bajo | pooling, culling, IA escalonada y presupuestos |
| Arte inconsistente | guía de arte y auditoría de assets |
| Refactor rompe sistemas | cambios incrementales y regresión |
| Alcance excesivo | implementar solo el hito activo |

Decisiones aplazadas: 3D completo, narrativa extensa, multijugador, monetización, mundo infinito. El MVP permanece 2D cenital con profundidad visual y sectores conectados.

## 21. Principio rector

**Primero hacer que el asteroide sea divertido de controlar y crecer. Después hacer que el universo sea digno de explorar.**

Cada feature, asset, efecto o refactor debe justificar su coste en diversión, claridad, estabilidad y rendimiento móvil.
