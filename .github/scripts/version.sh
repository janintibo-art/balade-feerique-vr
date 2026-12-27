#!/usr/bin/env bash
# Donne à cette fabrication son numéro (0.1.N) dans les réglages d'export et dans le projet.
set -euo pipefail
N="${1:-1}"
sed -i "s/^version\/code=.*/version\/code=${N}/" export_presets.cfg
sed -i "s/^version\/name=\"\([0-9]*\.[0-9]*\)\.[0-9]*\"/version\/name=\"\1.${N}\"/" export_presets.cfg
sed -i "s/^\(application\/\(file\|product\)_version=\"[0-9]*\.[0-9]*\)\.[0-9]*\.0\"/\1.${N}.0\"/" export_presets.cfg
sed -i "s/^config\/version=\"\([0-9]*\.[0-9]*\)\.[0-9]*\"/config\/version=\"\1.${N}\"/" project.godot
grep -E "^version/|_version=" export_presets.cfg
grep -E "^config/version" project.godot
