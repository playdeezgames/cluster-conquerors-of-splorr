#!/usr/bin/env bash
# OpenGame page art in assets/opengame/: the 1920x1080 banner (also the gallery card; tools/make_banner.py)
# and five gallery shots, real frames rendered natively as tools/make_shots.sh does, at 4x (480x270 fills
# 1920x1080 exactly). Uploads nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/opengame
python3 -I tools/make_banner.py
D="$(mktemp -d)"
trap 'rm -rf "$D"' EXIT
odin test src/game -collection:tggd=src -define:ODIN_TEST_THREADS=1 -define:DUMP_PLAY="$D" \
	-define:ODIN_TEST_NAMES=game.test_dump_play >/dev/null
python3 -I - "$D" <<'PY'
import sys
from PIL import Image
for i, name in enumerate(["map", "colony", "battle", "council", "watch"], 1):
    im = Image.open(f"{sys.argv[1]}/{name}.ppm")
    out = f"assets/opengame/shot-{i}-{name}.png"
    im.transform((1920, 1080), Image.AFFINE, (1 / 4, 0, 0, 0, 1 / 4, 0), Image.NEAREST).save(out, optimize=True)
    print(out)
PY
