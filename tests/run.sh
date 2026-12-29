#!/bin/sh
# Simula las 6 misiones, 3 a la vez. Uso: tests/run.sh [semilla] [dificultad 0-2] [partidas] [acc: con accesorios]
cd "$(dirname "$0")/.."
for g in "0 1 2" "3 4 5"; do for k in $g; do perl tests/gd.pl --headless --path . -s tests/sim.gd -- $k ${1:-100} ${2:-1} ${3:-14} $4 | head -12 & done; wait; done
