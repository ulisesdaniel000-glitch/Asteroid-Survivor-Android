# ASTEROID SURVIVOR — Dirección visual, menú y encuentros

**Versión:** 1.0  
**Rama:** development/roguelite-expedition-design  
**Estado:** aprobado como dirección de producción; implementación por lotes

## 1. Objetivo

Elevar la presentación de Asteroid Survivor para que se sienta como una expedición espacial inmersiva, sin abandonar la base 2D cenital/2.5D ni comprometer el rendimiento Android. El protagonista sigue siendo el asteroide controlado por el jugador.

La calidad visual debe provenir de composición, capas, siluetas, iluminación simulada, animación y feedback; no de llenar la pantalla con partículas o transparencias costosas.

## 2. Menú principal

Reemplazar la pantalla actual de título por una escena/pantalla de menú real, independiente del mundo y anclada a pantalla mediante CanvasLayer + Control.

Composición:
- Fondo espacial animado con parallax lento, estrellas de distintas profundidades, nebulosa y un planeta distante.
- Asteroide protagonista en primer plano, con rotación lenta, material detallado y partículas discretas.
- Título ASTEROID SURVIVOR y subtítulo corto.
- Acciones principales: **Nueva expedición**, **Registro/Descubrimientos**, **Ajustes**.
- Mostrar récord principal y último hito desbloqueado de forma secundaria.
- Transiciones cortas y suaves; ninguna animación debe retrasar la respuesta al toque.
- Nueva expedición lleva a una preparación breve (región inicial, objetivo y botón comenzar).
- Ajustes reutilizan SettingsManager existente.
- No mostrar opciones que todavía no funcionen. Registro/Descubrimientos puede permanecer bloqueado hasta que exista persistencia real.

El menú debe soportar 1280x720, relación de aspecto variable, safe areas y pantallas Android. El input del menú no puede interferir con joystick/freno de gameplay.

## 3. Dirección artística

**Identidad:** ciencia ficción espacial cinematográfica, con lectura clara tipo arcade premium. Paleta base azul profundo, índigo y carbón; acentos cian, turquesa, ámbar y violeta reservados para materiales, alertas y eventos.

### Fondo de juego
Crear un sistema de capas con paralaje:
1. Base de espacio oscuro con gradiente suave.
2. Campo estelar lejano, pequeño y lento.
3. Nebulosas amplias de baja opacidad, con formas orgánicas y movimiento casi imperceptible.
4. Estrellas intermedias con parallax moderado.
5. Polvo/partículas cercanas muy limitadas.
6. Planetas o lunas distantes, con terminador de luz, atmósfera sutil y rotación lenta.
7. Elementos del sector (cinturones, restos, siluetas) vinculados a la región.

Las capas deben desplazarse respecto a la cámara con factores distintos y repetirse sin saltos. Evitar dibujar círculos planos como sustituto de planetas. Usar texturas/arte original optimizado o dibujo procedural con terminador, ruido controlado, cráteres y anillo atmosférico.

### Asteroide jugador
- Silueta irregular y reconocible.
- Facetas y cráteres con dirección de iluminación consistente.
- Vetas/minerales que aparecen al absorber materiales.
- Grietas o brillo de núcleo al recibir daño/evolucionar.
- Escala y detalle progresivos según etapa.
- Efectos de absorción con trayectoria hacia el cuerpo, destello breve y feedback por material.

### Calidad escalable
- Low: fondo simplificado, menos estrellas/partículas, sin efectos decorativos costosos.
- Medium: parallax y nebulosa sencilla, partículas moderadas.
- High: planetas detallados, iluminación simulada y más capas.
- Ultra: efectos adicionales solo si el dispositivo mantiene estabilidad.
- Custom conserva los ajustes manuales.
Todos los niveles deben mantener contraste y legibilidad. El gameplay y la información no pueden desaparecer al bajar calidad.

## 4. Planetas y cuerpos de gran escala

Introducir cuerpos planetarios como objetos de mundo con escala y masa visualmente impresionantes, siempre con límites técnicos.

Tipos iniciales:
- Planeta rocoso distante: punto de interés visual; no colisionable hasta que el jugador entre en una zona de aproximación definida.
- Luna/planetoide: cuerpo cercano con gravedad ligera y superficie peligrosa.
- Planeta gigante: obstáculo de sector y encuentro especial; no debe aparecer aleatoriamente en la trayectoria inmediata del jugador.

Reglas de colisión:
- La aproximación se comunica mediante escala creciente, atmósfera, indicador de peligro y/o vibración visual.
- Una colisión no debe ser un simple daño idéntico al de un fragmento: debe producir impacto de gran escala, pérdida importante de integridad, desvío de velocidad y posible desprendimiento de masa.
- Si el cuerpo es demasiado grande, la colisión puede terminar la expedición; avisar antes y permitir escapar.
- No permitir daño inevitable por spawn o por cámara.
- El planeta debe tener colisión simplificada circular/convexa, independiente de su detalle gráfico.
- La gravedad se limita y amortigua; no simular N-cuerpos.

## 5. Amenazas alienígenas

Añadir vida extraterrestre como amenaza de encuentro, no como disparos constantes ni shooter tradicional. El jugador sigue siendo un asteroide: sus defensas y ataques nacen de masa, gravedad, fragmentación y movimiento.

### Enemigo inicial: Explorador alienígena
Una entidad biomecánica pequeña que detecta al jugador, lo sigue a distancia y realiza una embestida anunciada. Puede ser repelida con maniobra, choque contra obstáculos o una habilidad gravitatoria futura.

Estados de IA:
1. Dormido/patrulla.
2. Detectar: entra en rango y comunica alerta.
3. Acechar: mantiene distancia y busca un ángulo.
4. Preparar embestida: aviso visual/sonoro claro y ventana de evasión.
5. Embestir: trayectoria limitada, velocidad y duración acotadas.
6. Recuperar: queda vulnerable brevemente.
7. Retirarse o destruirse: según diferencia de masa/daño y balance.

Reglas de justicia:
- No generar enemigo dentro del radio visible cercano.
- No atacar inmediatamente al aparecer.
- Siempre anunciar embestidas y dar tiempo razonable para esquivar.
- Límite estricto de enemigos simultáneos y frecuencia.
- No exigir combate: escapar debe ser viable.
- Recompensas solo tras resolver el encuentro; nunca obligar a perseguir enemigos.

### Evolución futura
- Enjambre recolector: compite por recursos y huye si el jugador crece.
- Cazador: amenaza más peligrosa que requiere maniobra.
- Leviatán: encuentro raro de final de sector, con patrones anunciados.
No implementar todas las clases juntas. Primero validar un explorador.

## 6. Audio y feedback
- Menú: ambiente espacial y música breve opcional.
- Mundo: ambiente sutil, sin ruido continuo invasivo.
- Alien: señal de detección, carga de embestida y recuperación.
- Planeta: advertencia de proximidad, distorsión/impacto grave.
- Impactos: capas de golpe, fragmentación y vibración configurable.
Cada alerta debe tener señal visual además del audio. Los controles de música, efectos y ambiente deben ser independientes.

## 7. Orden de producción

### V1 — Menú y atmósfera
- Separar pantalla de título del HUD de gameplay.
- Construir menú principal con Nueva expedición y Ajustes funcionales.
- Fondo de menú con parallax, planeta distante y asteroide protagonista.
- Rehacer fondo del primer sector con capas reutilizables.
- Mantener CanvasLayer y controles táctiles existentes.
- QA de escalado, safe areas y rendimiento.

### V2 — Cuerpos planetarios
- Planeta distante decorativo primero.
- Después, luna/planetoide con gravedad limitada.
- Finalmente, planeta peligroso con advertencia, colisión especial y condición de derrota.
- Pruebas de límites, spawn seguro y comportamiento en Low.

### V3 — Primer encuentro alienígena
- Arte/silueta clara y animación de alerta.
- IA del Explorador con estados explícitos.
- Embestida anunciada, evasión y recuperación.
- Límite de entidad y dificultad gradual.
- Pruebas deterministas con semilla.

### V4 — Pulido visual
- Materiales y variación de superficie del asteroide.
- Efectos de absorción, daño y evolución.
- Audio, vibración y accesibilidad.
- Auditoría de recursos/licencias y benchmark en Moto G71.

## 8. Reglas técnicas y QA

- Mantener Godot 4.3 y renderer Compatibility para Android.
- No migrar a 3D completo para conseguir profundidad.
- Preferir assets originales o recursos con licencia verificada; documentar fuente y licencia.
- No descargar/integrar assets sin inspeccionar formato, tamaño, licencia y rendimiento.
- Separar menú, mundo, entidades y HUD; evitar seguir agregando responsabilidades a scripts/game.gd.
- No modificar la lógica estable de absorción/movimiento salvo que sea imprescindible y cubierto por tests.
- El fondo debe tener límites de dibujo y no crear nodos por estrella.
- Los planetas y enemigos deben tener límites de entidades y actualización escalonada.
- Añadir pruebas para: menú y navegación táctil; ajustes; retorno a menú; parallax independiente de HUD; planetas seguros; colisión y advertencia; IA y telegraph de embestida; Low/High.
- Compilar y pasar smoke tests antes de cada lote. Validar en Moto G71 antes de declarar terminado.
- No afirmar 60 FPS ni optimización sin medición en dispositivo.

## 9. Criterio de calidad

El resultado debe sentirse como un pequeño universo en movimiento, con un asteroide protagonista claramente iluminado y amenazas legibles. Cada elemento visual debe ayudar a la inmersión, la navegación o la comprensión del peligro. La espectacularidad nunca debe ocultar al jugador ni los controles.
