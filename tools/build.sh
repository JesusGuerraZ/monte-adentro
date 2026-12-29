#!/bin/sh
# Regenera los recursos propios. Los externos (people.py, ground.py, assets/ph) se explican en CREDITOS.md. Uso: tools/build.sh <python con numpy scipy scikit-image pillow fast-simplification>
cd "$(dirname "$0")"; P=${1:-python3}
$P characters.py asalto explosivos enfermera tirador & $P characters.py combatiente explorador ametralladorista comandante & $P characters.py patrullero sicario capataz gun_rifle gun_ak gun_mg gun_sniper & $P characters.py hat_casco hat_gorra hat_gorra2 hat_pava hat_pava2 hat_boina2 hat_sombrero hat_sombrero2 hat_trapo hat_gafas1 hat_gafas2 & $P props.py rock pebble log sacks crates fence tank jeep heli mine drum lab radio frailejon paja tree1 tree2 tree3 treefar palm banana coffee1 coffee2 fern & wait
[ "$2" = tex ] && { $P textures.py grass dirt litter concrete plaster bark rock wood & $P audio.py & $P textures.py clay fabric leaf_tree leaf_coffee leaf_palm leaf_banana leaf_fern leaf_frail leaf_paja & wait; }
