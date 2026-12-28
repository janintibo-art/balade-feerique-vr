#!/bin/bash
# tout.sh import | cuire mondes... | photo monde vues... | film mode ordre vitesse prefixe temps... | planche sortie images... | vignettes [mondes] | vitrine objet distance [angle:hauteur ...] | reglage | stereo | accrocs
# Les essais, qui rendent le code 1 quand ils echouent : essai script [arguments...] | simul monde [photos] [fin] [depart] | casque | pause
# Devant la commande : GODOT=/chemin/vers/godot (sinon celui du Bureau), MOBILE=1 EXTRA="--rendering-method gl_compatibility" (rendu Quest), N=lignes a montrer
G="${GODOT:-$USERPROFILE/Desktop/Godot_v4.7.2-stable_win64_console.exe}"; F="RID|leaked|Unreferenced|string_name|PagedAlloc|paged_alloc|^$|stable.official|Vulkan|OpenGL|object.cpp|pas de casque"
# Sans commande, la liste s'affiche plus bas, meme quand Godot manque
[ -z "$1" ] || command -v "$G" > /dev/null || { echo "Godot introuvable : $G. Donnez son chemin : GODOT=/chemin/vers/godot bash tools/tout.sh ..."; exit 1; }
# essayer lignes fin options... : lance un essai et montre ses premieres lignes. Il est bon s'il va au bout, dit sa phrase de fin et n'annonce ni echec ni erreur
essayer() {
	local n=$1 fin=$2 o c; shift 2; o=$(timeout 58 "$G" --xr-mode off --audio-driver Dummy --path . "$@" 2>&1); c=$?
	grep -vE "$F" <<< "$o" | head -$n
	if [ $c = 0 ] && grep -qE "$fin" <<< "$o" && ! grep -qE "ECHEC|(arrive|fini)=false|SCRIPT ERROR|SHADER ERROR|Parse Error" <<< "$o"; then return 0; fi
	[ $c = 124 ] && echo "== ESSAI COUPE au bout de 58 s" || echo "== ESSAI RATE (code de Godot : $c)"; return 1
}
case $1 in
import) timeout 50 "$G" --headless --xr-mode off --path . --import 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse|at: GDS" | head -20;;
cuire) shift; for m in "$@"; do timeout 55 "$G" --xr-mode off --audio-driver Dummy --resolution 320x180 --path . --quit-after 3 --script tools/cuire.gd -- $m 2>&1 | grep -vE "$F" & done; wait;;
photo) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy $EXTRA --path . --quit-after 9000 res://tools/photo.tscn -- "$@" 2>&1 | grep -vE "$F";;
film) shift; timeout ${T:-58} "$G" --xr-mode off --audio-driver Dummy $EXTRA --path . --quit-after 90000 res://tools/film.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
vignettes) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution 320x180 --path . --quit-after 9000 res://tools/vignettes.tscn -- "$@" 2>&1 | grep -vE "$F";;
vitrine) shift; timeout 40 "$G" --xr-mode off --audio-driver Dummy --resolution ${RES:-800x600} $EXTRA --path . --quit-after 900 res://tools/vitrine.tscn -- "$@" 2>&1 | grep -vE "$F";;
planche) shift; timeout 40 "$G" --headless --xr-mode off --path . --quit-after 3 --script tools/planche.gd -- "$@" 2>&1 | grep -E "SCRIPT|Parse";;
simul) shift; [[ $1 = canyoning* ]] && EXTRA="--fixed-fps 72 $EXTRA"   # sinon, un PC occupe n'arrive pas au bout du canyon a temps
	essayer ${N:-40} "TOUT BON" --resolution ${RES:-960x540} $EXTRA --quit-after 90000 res://tools/simul_vr.tscn -- "$@"; exit;;
casque) essayer ${N:-60} "TOUT BON" --resolution ${RES:-960x540} $EXTRA --quit-after 90000 res://tools/casque.tscn; exit;;
pause) essayer ${N:-60} "TOUT BON" --resolution ${RES:-960x540} $EXTRA --quit-after 90000 res://tools/pause.tscn; exit;;
reglage) shift; timeout 58 "$G" --xr-mode off --audio-driver Dummy --resolution 480x270 --rendering-method gl_compatibility --path . --quit-after 90000 res://tools/reglage.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
stereo) shift; timeout 58 "$G" --audio-driver Dummy $EXTRA --path . --quit-after 90000 res://tools/stereo.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
accrocs) shift; MOBILE=1 timeout 58 "$G" --audio-driver Dummy --rendering-method gl_compatibility --resolution 1440x792 $EXTRA --path . --quit-after 900000 res://tools/accrocs.tscn -- "$@" 2>&1 | grep -vE "$F" | head -${N:-40};;
essai) shift; essayer ${N:-60} "==|lieux" --headless --quit-after 3 --script tools/$1.gd -- "${@:2}"; exit;;
*) sed -n "2,4s/^# //p" "$0"; exit 1;;
esac
exit 0
