#!/bin/bash

# Builds preview.png for the README: four windows cut out of pictures/.
# Needs ImageMagick.

set -euo pipefail

cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")/.."

window=762x522+219+252
views=()
for picture in dark-running dark-end light-list light-setup; do
  views+=("(" "pictures/$picture.webp" -crop "$window" +repage ")")
done

magick montage "${views[@]}" -tile 2x2 -geometry +12+12 -background none miff:- |
  magick miff:- -shave 12x12 +repage -strip -colors 200 -depth 8 -define png:compression-level=9 preview.png
