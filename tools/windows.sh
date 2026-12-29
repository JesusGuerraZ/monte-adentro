#!/bin/sh
# ZIP de Windows con el motor oficial firmado (el .exe exportado no lleva firma y Smart App Control lo bloquea).
# No cambiar el .exe (ni el icono): se rompe la firma. Godot carga solo el .pck que tenga su mismo nombre.
# Uso: tools/windows.sh <Godot_v4.8-stable_win64.exe>
set -e; [ -f "$1" ]; exe=$(cd "$(dirname "$1")" && pwd)/$(basename "$1"); cd "$(dirname "$0")/.."; d=build/windows/MonteAdentro; mkdir -p $d
godot --headless --path . --export-pack "Windows" "$PWD/$d/MonteAdentro.pck"; cp "$exe" $d/MonteAdentro.exe
printf 'MONTE ADENTRO (Windows)\r\n\r\n1. Extrae toda la carpeta del ZIP.\r\n2. Abre MonteAdentro.exe.\r\n\r\nMonteAdentro.exe y MonteAdentro.pck deben quedar juntos y con el mismo nombre.\r\nMonteAdentro.exe es el motor oficial Godot, sin cambios y firmado por sus autores. El juego esta en el .pck.\r\n' > $d/LEEME.txt
cd build/windows; rm -f MonteAdentro-windows.zip; zip -qr -1 MonteAdentro-windows.zip MonteAdentro
