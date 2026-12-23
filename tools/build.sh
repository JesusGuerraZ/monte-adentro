#!/bin/sh
# Regenera todos los recursos. Uso: tools/build.sh <python con numpy scipy scikit-image pillow fast-simplification>
cd "$(dirname "$0")"; P=${1:-python3}
$P characters.py asalto explosivos enfermera tirador civil0 & $P characters.py combatiente explorador ametralladorista comandante civil1 & $P characters.py patrullero sicario capataz contador asalto2 tirador2 gun_rifle gun_ak gun_mg gun_sniper & $P props.py rock pebble log sacks crates fence tank jeep heli mine drum lab radio frailejon paja tree1 tree2 tree3 treefar palm banana coffee1 coffee2 fern & wait
[ "$2" = tex ] && { $P textures.py grass dirt litter concrete plaster bark rock wood & $P audio.py & $P textures.py clay fabric leaf_tree leaf_coffee leaf_palm leaf_banana leaf_fern leaf_frail leaf_paja & wait; }
