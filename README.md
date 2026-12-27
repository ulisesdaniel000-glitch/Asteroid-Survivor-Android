# Asteroid Survivor

Juego de supervivencia, exploración y evolución espacial en desarrollo con **Godot 4.3**, con destino inicial Android ARM64.

## Dirección de producto aprobada

El protagonista será el asteroide: el jugador comienza como un fragmento vulnerable, recolecta materia, crece, desarrolla capacidades y explora regiones cada vez más peligrosas. La dirección combina supervivencia, exploración y evolución.

**Documentación rectora:**
- [Documento maestro de diseño (GDD)](docs/GAME_DESIGN_MASTER.md): visión, pilares, bucle, movimiento, masa, absorción, materiales, evolución, IA, regiones, UX, arte, audio, rendimiento, arquitectura, hitos y criterios de aceptación.
- [Directiva maestra de desarrollo para IA](docs/AI_DEVELOPMENT_DIRECTIVE.md): roles del equipo, reglas de repositorio, método de trabajo, calidad, QA y primera orden de ejecución.
- [Auditoría de assets](docs/ASSET_AUDIT.md): procedencia, licencias y estado real de recursos.
- [CI y validación](docs/CI.md): importación, pruebas y exportación.

## Estado actual — base técnica previa al rediseño

La rama de desarrollo contiene un prototipo arcade 2D funcional anterior a la nueva dirección:
- Canvas horizontal 1280×720.
- Pantalla de título y controles táctiles/escritorio.
- Movimiento de nave mediante toque/arrastre.
- Disparo automático, asteroides, colisiones, puntuación y tres vidas.
- Reinicio tras game over.
- Récord local persistente.
- Sprites SVG originales de nave, asteroides, proyectil y explosión.
- Ajustes Low, Medium, High, Ultra y Custom.
- Configuración local en user://settings.cfg.
- Renderizador Godot Compatibility.
- Preset de exportación Android ARM64 y workflows de validación/exportación.

**Importante:** este prototipo anterior es la base técnica, no la versión jugable definitiva del concepto nuevo. El cambio de nave/shooter a asteroide protagonista todavía debe implementarse siguiendo los hitos del GDD. No interpretar las funciones del prototipo como funciones ya completadas del rediseño.

## Plataforma y exportación Android

- Motor: Godot 4.3.
- ABI: arm64-v8a.
- Orientación: horizontal.
- Preset: Android ARM64.
- Package ID provisional de pruebas: com.ulisesdaniel.asteroidsurvivor.
- Firma debug únicamente; no hay keystore de publicación ni secretos de release en el repositorio.

El workflow Android exporta y valida un APK debug como artefacto de GitHub Actions. Una validación headless exitosa no equivale a exportar un APK ni a probarlo en un dispositivo. El rendimiento real requiere pruebas en el Moto G71.

## Principios de producción

- Trabajar en development/stability-first-pass.
- No modificar main ni hacer merge sin autorización expresa.
- Implementar un hito por vez.
- Preservar ajustes, guardado y CI mientras se reemplaza el gameplay.
- Validar importación, smoke tests y exportación Android.
- No declarar rendimiento o instalación real sin evidencia.
- Auditar licencias y contenido real antes de integrar assets externos.
- Priorizar calidad visual escalable y rendimiento móvil medido.

## Abrir el proyecto

1. Abrir el proyecto en Godot 4.3.
2. Importar recursos.
3. Ejecutar la escena principal (F6) o el proyecto (F5).
