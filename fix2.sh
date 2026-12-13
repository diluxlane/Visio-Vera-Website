#!/usr/bin/env bash
# Fast fix pass: download only the files the first pass missed, using the page's
# own data arrays (no HEAD probing of guessed paths), rebuild their 700px
# variants, drop the dead language-menu script on the privacy page, push.
set -euo pipefail
SITE="https://visio-vera.com"
REPO_DIR="${1:-$(pwd)}"
WORK="$(mktemp -d)"
cd "$WORK"

curl -fsSL "$SITE/en/" -o home.html

cat > list_assets.py <<'PYEOF'
import json, re
html = open("home.html", encoding="utf-8").read()
code = "\n;\n".join(m.group(1) for m in re.finditer(
    r'<script(?![^>]*type="(?:application/ld\+json|importmap)")[^>]*>([\s\S]*?)</script>', html))
decls = {}
for m in re.finditer(r'(?:^|\n)\s*(?:const|let|var)\s+([A-Za-z_$][\w$]*)\s*=\s*', code):
    name, start = m.group(1), m.end()
    i, depth, q = start, 0, None
    while i < len(code):
        c = code[i]
        if q:
            if c == "\\": i += 1
            elif c == q: q = None
        elif c in "\"'`": q = c
        elif c in "([{": depth += 1
        elif c in ")]}":
            depth -= 1
            if depth < 0: break
        elif c == ";" and depth == 0: break
        i += 1
    expr = code[start:i].strip()
    if not expr or expr[0] not in "[{" or "=>" in expr or "function" in expr:
        continue
    try: decls[name] = json.loads(expr)
    except Exception: pass

paths = set()
def add(d, n, ext=".jpg"):
    if n: paths.add(f"media/{d}/{n}{ext}")

for p in decls.get("PROJ", []):
    for ph in p.get("ph", []): add("img", ph[0])
    if p.get("vs"): add("video", p["vs"], ".mp4"); add("poster", p["vs"])
for cat, items in (decls.get("GAL") or {}).items():
    for it in items: add("img", it[0])
for cat, stacks in (decls.get("GALSTACK") or {}).items():
    for st in stacks:
        for s in st.get("s", []): add("img", s)
for cat, fold in (decls.get("GALFOLD") or {}).items():
    for s in fold.get("s", []): add("img", s)
for r in decls.get("REELS", []):
    add("video", "reel-" + r[0], ".mp4"); add("poster", "reel-" + r[0]); add("thumb", "reel-" + r[0])
for d in decls.get("DENT", []):
    add("video", "dn-" + d[0], ".mp4"); add("poster", "dn-" + d[0]); add("thumb", "dn-" + d[0]); add("img", "dn-" + d[0])
for b in decls.get("BR", []):
    if b.get("im"): add("img", b["im"])
for l in decls.get("LOGOS", []):
    add("logos-m", l[0], ".png")
for k in (decls.get("LD") or {}).keys():
    add("logos-m", k, ".png")
for cat, items in (decls.get("EVID") or {}).items():
    for it in items:
        add("video", it[1], ".mp4"); add("poster", it[1])
print("\n".join(sorted(paths)))
PYEOF
python3 list_assets.py > assets.txt
echo "assets referenced by the page: $(wc -l < assets.txt)"

cat > get_missing.py <<'PYEOF'
import os, subprocess
REPO = os.environ["REPO_DIR"]
BASE = "https://visio-vera.com/"
paths = [p.strip() for p in open("assets.txt") if p.strip()]
missing = [p for p in paths if not os.path.exists(os.path.join(REPO, p))]
print("missing locally:", len(missing))
ok = 0
for p in missing:
    dst = os.path.join(REPO, p)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    r = subprocess.run(["curl", "-fsSL", "--max-time", "90", "-o", dst, BASE + p], capture_output=True)
    if r.returncode == 0 and os.path.getsize(dst) > 0:
        ok += 1
    else:
        print("still missing on the original:", p)
print("downloaded:", ok)
PYEOF
REPO_DIR="$REPO_DIR" python3 get_missing.py

cat > variants.py <<'PYEOF'
import glob, os
from PIL import Image
REPO = os.environ["REPO_DIR"]
made = 0
for f in glob.glob(os.path.join(REPO, "media/img/*.jpg")):
    if f.endswith("-700.jpg"): continue
    small = f.replace(".jpg", "-700.jpg")
    if os.path.exists(small): continue
    im = Image.open(f).convert("RGB")
    s = im if im.width <= 700 else im.resize((700, round(im.height * 700 / im.width)), Image.LANCZOS)
    s.save(small, "JPEG", quality=72, optimize=True, progressive=True)
    made += 1
print("700px variants created:", made)
import pathlib
p = pathlib.Path(REPO) / "privatnost.html"
t = p.read_text(encoding="utf-8")
lines = t.split("\n")
kept = [l for l in lines if ".langsw" not in l]
if len(kept) != len(lines):
    p.write_text("\n".join(kept), encoding="utf-8")
print("dead language script lines removed:", len(lines) - len(kept))
PYEOF
REPO_DIR="$REPO_DIR" python3 variants.py

cd "$REPO_DIR"
git add -A
git -c user.name="Dilux Lane" -c user.email="$(git config user.email)" commit -q -m "Add the gallery photos the first pass missed, their 700px variants, and drop the dead language script on the privacy page"
git push origin HEAD
echo "== done $(git log --oneline -1)"
