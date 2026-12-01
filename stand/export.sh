#!/usr/bin/env bash
# Exports each part of the stand as an .obj file next to this script.
# Set OPENSCAD if openscad isn't on your PATH.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

for part in base post arm holder bolt; do
    echo "Exporting $part.obj"
    "${OPENSCAD:-openscad}" --backend=manifold --quiet \
        -D "part=\"$part\"" -o "$part.obj" stand.scad
done
