# Monte Adentro

Juego táctico por turnos en 3D, inspirado en XCOM 2 y ambientado en una provincia ficticia de Colombia en 2004. Hecho con Godot 4.8. **Beta 0.8: Acto I completo, con 6 misiones y soldados personalizables.**

## Jugar

Descarga la última versión en [Releases](../../releases):

- **macOS:** descomprime `MonteAdentro-mac.zip`. La app no está notarizada por Apple; si macOS la bloquea, autorízala en Ajustes del Sistema > Privacidad y seguridad.
- **Windows:** descarga `MonteAdentro-windows.zip`, extrae la carpeta y abre `MonteAdentro.exe`. No hace falta instalar Godot. El `.exe` suelto trae lo mismo en un solo archivo, pero no está firmado y Windows puede bloquearlo.

Desde el código, con Godot 4.8: `godot --path .`

## Controles

Clic para mover y apuntar, WASD para la cámara, Q/E para girar, 1 a 9 para habilidades, Espacio para confirmar, Esc para cancelar o pausar y F11 para pantalla completa.

## Idiomas

Español, inglés y portugués de Brasil. La primera vez usa el del sistema; se cambia en Opciones.

## Sobre el tema

Las facciones y los personajes son ficticios. El juego nunca premia matar, y su archivo histórico cita hechos reales con sus fuentes. El diseño completo está en [docs/GDD.md](docs/GDD.md).

## Desarrollo

- `scripts/`: juego. `rules.gd` contiene las reglas, sin gráficos.
- `tools/`: generan o adaptan los modelos, texturas y sonidos de `assets/`.
- `tests/run.sh`: simula las seis misiones.
- `assets/i18n/text.csv`: traducciones. Tras editarlo: `godot --headless --import` y `godot --headless -s tests/i18n.gd`.

## Créditos

Rostros de MakeHuman, cuerpos de Grab3D, captura de movimiento de Microsoft Rocketbox (MIT), clips de Quaternius, armas de vinish.dev (CC BY 4.0), escenario de Poly Haven y sonidos grabados de varios autores. Lo demás es CC0. Detalle en [CREDITOS.md](CREDITOS.md).
