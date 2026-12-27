# Asteroid Survivor

Juego 2D de supervivencia, exploración y evolución espacial desarrollado con **Godot 4.3**, con destino inicial Android ARM64.

## Dirección de producto

El jugador ES un asteroide: comienza como un fragmento vulnerable, absorbe materia, crece, desarrolla capacidades y explora un universo hostil.

**Documento rector:** [Game Design Master](docs/GAME_DESIGN_MASTER.md).

## Estado real del prototipo

La rama `development/stability-first-pass` contiene actualmente una primera versión jugable del concepto de asteroide protagonista:

- Asteroide irregular controlado en 360°.
- Movimiento con aceleración, inercia, límite de velocidad y frenado.
- Cámara `Camera2D` con suavizado que sigue al protagonista.
- Fragmentos de silicato, metal, hielo y cristal.
- Absorción de cuerpos menores, aumento de masa y radio.
- Colisiones con cuerpos grandes, daño e invulnerabilidad temporal.
- Cinco etapas visuales basadas en masa.
- Campo estelar y resplandor nebular configurables.
- Efectos de absorción limitados.
- Récord de crecimiento persistente.
- Controles táctiles y teclado.
- Perfiles gráficos Low, Medium, High, Ultra y Custom.

### Arquitectura de interfaz

El HUD y los controles táctiles están separados del mundo:

- `scenes/main.tscn` contiene el mundo `Node2D`, la escena `GameHUD` y el menú de configuración.
- `scenes/ui/game_hud.tscn` monta un `Control` de pantalla completa dentro de un `CanvasLayer`.
- El HUD, joystick y freno se dibujan en coordenadas de pantalla y no siguen a la `Camera2D`.
- Los identificadores de toque del joystick y del freno se gestionan por separado para que soltar un dedo no cancele el otro control.
- El menú de configuración se dibuja en una capa superior al HUD.

Esta separación es la primera etapa de una arquitectura de UI más completa. El menú de pausa, accesibilidad avanzada y pantallas de expedición siguen pendientes.

## Limitaciones conocidas

- La lógica principal del mundo todavía está concentrada en `scripts/game.gd`; su refactorización debe ser gradual.
- La pausa completa todavía no está implementada.
- Las cinco etapas son umbrales de masa y cambios visuales básicos, no un árbol de evolución.
- No hay todavía IA rival, sectores explorables, economía de mejoras ni progresión de expediciones.
- El rendimiento real debe medirse en el Moto G71; los perfiles gráficos no constituyen por sí solos una prueba de FPS.

## Plataforma y exportación Android

- Motor: Godot 4.3.
- Renderizador: Compatibility / OpenGL.
- ABI: arm64-v8a.
- Orientación: horizontal.
- Dispositivo de referencia: Motorola Moto G71.
- Package ID de pruebas: `com.ulisesdaniel.asteroidsurvivor`.
- Firma debug únicamente; no hay keystore de publicación en el repositorio.

El workflow Android exporta un APK debug. La importación headless, el smoke test, la exportación, la instalación y el rendimiento en dispositivo son niveles de validación diferentes.

## Documentación

- [Game Design Master](docs/GAME_DESIGN_MASTER.md): visión, bucle, gameplay, UX, arte, rendimiento y hitos.
- [Directiva de desarrollo para IA](docs/AI_DEVELOPMENT_DIRECTIVE.md): roles, reglas de repositorio, ejecución y QA.
- [Auditoría de assets](docs/ASSET_AUDIT.md): procedencia, licencias y estado real de recursos.
- [CI y validación](docs/CI.md): importación, pruebas y exportación Android.

## Reglas de desarrollo

- Trabajar en `development/stability-first-pass`.
- No modificar `main`, hacer merge ni abrir PR sin autorización expresa.
- Implementar un lote verificable por vez.
- Preservar gameplay, controles, ajustes y guardado.
- No declarar rendimiento real sin benchmarks en el dispositivo objetivo.
- Auditar licencias y contenido antes de integrar assets externos.

## Abrir el proyecto

1. Abrir el proyecto en Godot 4.3.
2. Importar recursos.
3. Ejecutar el proyecto con F5.
