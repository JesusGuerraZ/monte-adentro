#!/bin/sh
# Regenera los recursos propios. Los externos (people.py, cuerpos.py, anim.py, arboles.py, ground.py, sonido.py, assets/ph) se explican en CREDITOS.md. Uso: tools/build.sh <python con numpy scipy scikit-image pillow fast-simplification>
cd "$(dirname "$0")"; P=${1:-python3}
$P characters.py gun_rifle gun_ak gun_mg gun_sniper & $P characters.py hat_boina2 hat_sombrero hat_sombrero2 hat_trapo hat_gafas1 hat_gafas2 & $P props.py rock pebble log sacks crates fence tank jeep heli mine drum lab radio frailejon paja palm banana fern & wait
[ "$2" = tex ] && { $P textures.py grass dirt litter concrete plaster bark rock wood & $P audio.py & $P textures.py clay fabric leaf_palm leaf_banana leaf_fern leaf_frail leaf_paja & wait; }
