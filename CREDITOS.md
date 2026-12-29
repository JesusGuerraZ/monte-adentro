# Créditos

El material externo es **CC0** (dominio público), salvo dos excepciones que piden conservar su aviso: la captura de movimiento de **Microsoft Rocketbox (MIT)** y dos armas de **vinish.dev (CC BY 4.0)**. El juego muestra estos avisos en *Créditos*.

## Personas: MakeHuman

Cuerpos, rostros, piel, ojos, pelo y ropa. Se usan solo los recursos, no el código del programa (AGPL).

- Malla base y rostros: <https://github.com/makehumancommunity/makehuman>, carpeta `makehuman/data`.
- Paquetes: <https://static.makehumancommunity.org/assets/assetpacks.html> (`makehuman_system_assets`, `skins01`, `skins02`, `bodyparts05`, `hats01`, `hats02`, `gloves01`, `shoes01`, `pants01`, `shirts01`, `hair01`, `eyebrows01`, `glasses01`, `suits02`, `equipment01`). Cada uno se extrae en una carpeta con su nombre.
- Regenerar: `python tools/people.py <makehuman/data> <carpeta de paquetes>`.

## Cuerpos y uniformes: Grab3D

Soldados, combatientes, civil, casco y pava. Página: <https://grab3d.com>. Licencia CC0: <https://grab3d.com/license/>.

- **Origen:** según el propio sitio, sus modelos de alto detalle parten de mallas generadas con inteligencia artificial (Meshy) y se retocan en Blender.
- Modelos: `soldier`, `female-soldier`, `jungle-explorer` y `man-in-t-shirt`, en versión *rigged*.
- Regenerar: `python tools/cuerpos.py <carpeta con los GLB>`.

## Animaciones

**Microsoft Rocketbox** (MIT): <https://github.com/microsoft/Microsoft-Rocketbox>. Captura de movimiento para trote, carrera, caminata, cojera y reposo. Clips: `m_run_neutral`, `m_run_fast_01`, `m_walk_neutral`, `f_run_neutral`, `m_run_injured`, `m_idle_neutral_01`, `f_idle_neutral_01`, `m_idle_look_around_01`, `m_idle_nervous_01`, `m_crouch_idle` y `m_gestic_talk_neutral_01`.

**Quaternius** (CC0): [Universal Animation Library](https://opengameart.org/content/universal-animation-library) y [Universal Animation Library 2](https://opengameart.org/content/universal-animation-library-2). 

Regenerar: `godot --headless --path . -s tools/anim.gd -- <carpeta FBX> <GLB 1> <GLB 2>`.

<details><summary>Licencia MIT de Microsoft Rocketbox</summary>

MIT License

Copyright (c) 2020 Microsoft

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

</details>

## Armas

- [Assault Rifle y Sniper Rifle](https://vinish.dev/free-3d-models/weapons), de vinish.dev, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Modificados: escala, colores, culata y materiales.
- [bolt_action_rifle_7_62](https://polyhaven.com/a/bolt_action_rifle_7_62), de Poly Haven (CC0).
- AK y ametralladora: modelos propios.
- Regenerar: `python tools/armas.py <carpeta de vinish.dev> <carpeta de Poly Haven>`.

## Escenario: Poly Haven

Licencia: <https://polyhaven.com/license>. Versiones de 1k.

- Modelos (`assets/ph/`): [SchoolChair_01](https://polyhaven.com/a/SchoolChair_01), [SchoolDesk_01](https://polyhaven.com/a/SchoolDesk_01), [ammo_box](https://polyhaven.com/a/ammo_box), [anthurium_botany_01](https://polyhaven.com/a/anthurium_botany_01), [barrel_03](https://polyhaven.com/a/barrel_03), [calathea_orbifolia_01](https://polyhaven.com/a/calathea_orbifolia_01), [fern_02](https://polyhaven.com/a/fern_02), [metal_jerrycan_green](https://polyhaven.com/a/metal_jerrycan_green), [nettle_plant](https://polyhaven.com/a/nettle_plant), [old_tyre](https://polyhaven.com/a/old_tyre), [plastic_crate_02](https://polyhaven.com/a/plastic_crate_02), [plastic_monobloc_chair_01](https://polyhaven.com/a/plastic_monobloc_chair_01), [portable_generator](https://polyhaven.com/a/portable_generator), [rock_moss_set_01](https://polyhaven.com/a/rock_moss_set_01), [small_lpg_tank](https://polyhaven.com/a/small_lpg_tank), [tree_stump_01](https://polyhaven.com/a/tree_stump_01), [vintage_radio_transceiver](https://polyhaven.com/a/vintage_radio_transceiver), [weed_plant_02](https://polyhaven.com/a/weed_plant_02), [wooden_bucket_01](https://polyhaven.com/a/wooden_bucket_01), [wooden_military_crate](https://polyhaven.com/a/wooden_military_crate).
- Árboles y cafetos (`tools/arboles.py`): [tree_small_02](https://polyhaven.com/a/tree_small_02), [island_tree_02](https://polyhaven.com/a/island_tree_02), [searsia_lucida](https://polyhaven.com/a/searsia_lucida).
- Texturas (`tools/ground.py`, con el color ajustado al juego): [leafy_grass](https://polyhaven.com/a/leafy_grass), [brown_mud_dry](https://polyhaven.com/a/brown_mud_dry), [forest_leaves_03](https://polyhaven.com/a/forest_leaves_03), [concrete_floor_worn_001](https://polyhaven.com/a/concrete_floor_worn_001), [white_rough_plaster](https://polyhaven.com/a/white_rough_plaster), [bark_willow](https://polyhaven.com/a/bark_willow), [rock_face_03](https://polyhaven.com/a/rock_face_03), [rough_wood](https://polyhaven.com/a/rough_wood), [clay_plaster](https://polyhaven.com/a/clay_plaster).

## Sonido y música

Se montan con `tools/sonido.py`.

- Disparos: [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library).
- Pasos: [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone).
- Explosiones: [25 CC0 bang/firework SFX](https://opengameart.org/content/25-cc0-bang-firework-sfx). Recargas: [Gun reload sounds](https://opengameart.org/content/gun-reload-sounds) y [Handgun reload](https://opengameart.org/content/handgun-reload-sound-effect). Tela y caídas: [Sound Effects Pack](https://opengameart.org/content/sound-effects-pack), de Owlish Media.
- Ambientes de Freesound: [450535](https://freesound.org/s/450535/) de kyles, [871624](https://freesound.org/s/871624/) de Clément_Baudet y [673287](https://freesound.org/s/673287/) de felix.blume.
- Música: [Laments of the War](https://opengameart.org/content/laments-of-the-war), [Determined Pursuit](https://opengameart.org/content/determined-pursuit-epic-orchestra-loop), [Dark Sci-Fi Audio Pack](https://opengameart.org/content/dark-sci-fi-audio-pack), [New Sunrise](https://opengameart.org/content/new-sunrise) y [Horror Atmosphere](https://opengameart.org/content/horror-atmosphere), de Juhani Junkala.

## Propio

AK, ametralladora, vehículos, palmas, casas, interfaz, viento del páramo, sonidos de radio y algunos efectos: generados por `tools/` y `scripts/`.
