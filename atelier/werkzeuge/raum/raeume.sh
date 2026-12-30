#!/bin/bash
# Rechnet alle Hintergründe neu (dauert auf einem M2 ungefähr eine Dreiviertelstunde):  bash atelier/werkzeuge/raum/raeume.sh [Proben] [Verkleinerung] [Raum]
# Ergebnis: atelier/raeume/RAUM_quer.jpg, RAUM_hoch.jpg und die besseren Maschinen als Ausschnitte RAUM_quer_m1.jpg ...
# Was in lage.txt steht (wo Maschine und Schriftzug im Bild sind), kommt nach hintergrund.gd.
cd "$(dirname "$0")"; ZIEL=../../raeume; mkdir -p $ZIEL; TMP=$(mktemp -d); P=${1:-144}; K=${2:-1.25}; N=(dachkammer laden salon modehaus buehne)
clang++ -O3 -ffast-math -march=native -std=c++17 raeume.cpp -o $TMP/raeume || exit 1
mach() { $TMP/raeume $1 $2 $3 $P $K $TMP/b.ppm 2>/dev/null | sed "s/^/${N[$1]} $2 $3 /" >> $TMP/lage.txt; sips -s format jpeg -s formatOptions 88 $TMP/b.ppm --out $ZIEL/$4.jpg >/dev/null; echo "$4 fertig $(date +%H:%M:%S)"; }
for f in quer hoch; do for r in ${3:-0 1 2 3 4}; do mach $r $f 0 ${N[$r]}_$f; done; done
for f in quer hoch; do for r in ${3:-0 1 2 3}; do [ $r = 4 ] || for m in 1 2 3; do mach $r $f $m ${N[$r]}_${f}_m$m; done; done; done
cat lage.txt 2>/dev/null >> $TMP/lage.txt; sort -u -k1,4 $TMP/lage.txt > lage.txt; rm -r $TMP
