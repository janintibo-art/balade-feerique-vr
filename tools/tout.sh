#!/bin/bash
# tout.sh import | cuire mondes... | photo monde vues... | film mode ordre vitesse prefixe temps... | planche sortie images... | vignettes [mondes] | vitrine objet distance [angle:hauteur ...] | casque
G="${GODOT:-$USERPROFILE/Desktop/Godot_v4.7.2-stable_win64_console.exe}"; F="RID|leaked|Unreferenced|string_name|PagedAlloc|paged_alloc|^$|stable.official|Vulkan|OpenGL|object.cpp|pas de casque"
case $1 in
import) timeout 50 "$G" --headless --xr-mode off --path . --import 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse|at: GDS" | head -20;;
cuire) shift; for m in "$@"; do timeout 55 "$G" --xr-mode off --audio-driver Dummy --resolution 320x180 --path . --quit-after 3 --script tools/cuire.gd -- $m 2>&1 | grep -vE "$F" & done; wait;;
photo) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy $EXTRA --path . --quit-after 9000 res://tools/photo.tscn -- "$@" 2>&1 | grep -vE "$F";;
film) shift; timeout ${T:-58} "$G" --xr-mode off --audio-driver Dummy $EXTRA --path . --quit-after 90000 res://tools/film.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
vignettes) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution 320x180 --path . --quit-after 9000 res://tools/vignettes.tscn -- "$@" 2>&1 | grep -vE "$F";;
vitrine) shift; timeout 40 "$G" --xr-mode off --audio-driver Dummy --resolution ${RES:-800x600} $EXTRA --path . --quit-after 900 res://tools/vitrine.tscn -- "$@" 2>&1 | grep -vE "$F";;
planche) shift; timeout 40 "$G" --headless --xr-mode off --path . --quit-after 3 --script tools/planche.gd -- "$@" 2>&1 | grep -E "SCRIPT|Parse";;
simul) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution ${RES:-960x540} $EXTRA --path . --quit-after 90000 res://tools/simul_vr.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
casque) timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution ${RES:-960x540} $EXTRA --path . --quit-after 90000 res://tools/casque.tscn 2>&1 | grep -vE "$F" | head -${N:-60};;
reglage) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution 480x270 --rendering-method gl_compatibility --path . --quit-after 90000 res://tools/reglage.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
stereo) shift; timeout 58 "$G" --audio-driver Dummy $EXTRA --path . --quit-after 90000 res://tools/stereo.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
accrocs) shift; MOBILE=1 timeout 58 "$G" --audio-driver Dummy --rendering-method gl_compatibility --resolution 1440x792 $EXTRA --path . --quit-after 900000 res://tools/accrocs.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
essai) shift; timeout 58 "$G" --headless --xr-mode off --audio-driver Dummy --path . --quit-after 3 --script tools/$1.gd -- "${@:2}" 2>&1 | grep -vE "$F" | head -${N:-60};;
esac
exit 0
