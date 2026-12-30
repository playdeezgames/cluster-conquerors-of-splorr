#!/usr/bin/env bash
# Builds the shipping wasm into build/opengame/ for OpenGame (opengame.json's build.command and output).
# Same as the Pages build, minus the parts of web/index.html and web/manual.html marked pages:start to
# pages:end: the footer (the user's rule, December 11, 2026: OpenGame's sandboxed frame blocks links; the
# credits, the AI statement and the manual are in the menu, H) and the LootLocker feedback form.
# Does not commit, push or deploy.
set -euo pipefail
cd "$(dirname "$0")/.."
tools/build.sh --size >/dev/null
rm -rf build/opengame
mkdir -p build/opengame
cp -r build/web/{index.html,manual.html,odin.js,game.wasm,sfx} build/opengame/
python3 -I - build/opengame <<'PY'
import re, sys
PAGES = r"[ \t]*(?:<!--|//) pages:start.*?pages:end(?: -->)?\n"
for name, steps in {
    "index.html": (("pages-only parts", PAGES, "", 6),
                   ("footer height", r"100vh - (?:40|24)px", "100vh", 4)),
    "manual.html": (("pages-only parts", PAGES, "", 2),),
}.items():
    p = f"{sys.argv[1]}/{name}"
    s = open(p).read()
    for what, pattern, new, want in steps:
        s, n = re.subn(pattern, new, s, flags=re.S)
        if n != want:
            sys.exit(f"opengame.sh: {name}: {what}: {n} found, not {want}")
    for left in ("eedback", "<footer", "LootLocker", "http"):
        if left in s:
            sys.exit(f"opengame.sh: '{left}' is still in {name}")
    open(p, "w").write(s)
PY
echo "build/opengame/ ready: $(du -sh build/opengame | cut -f1)"
