#!/usr/bin/env bash
# Donne à cette fabrication son numéro (0.2.N) dans les réglages d'export et dans le projet.
# Le début (0.2) est écrit à un seul endroit : config/version, dans project.godot.
set -euo pipefail
N="${1:-1}"
V="$(sed -n 's/^config\/version="\([0-9]*\.[0-9]*\).*/\1/p' project.godot)"
V="${V:?pas de numéro dans project.godot}.${N}"
sed -i "s/^version\/code=.*/version\/code=${N}/" export_presets.cfg
sed -i "s/^version\/name=.*/version\/name=\"${V}\"/" export_presets.cfg
sed -i "s/^\(application\/\(file\|product\)_version\)=.*/\1=\"${V}.0\"/" export_presets.cfg
sed -i "s/^config\/version=.*/config\/version=\"${V}\"/" project.godot
grep -E "^version/|_version=" export_presets.cfg
grep -E "^config/version" project.godot
