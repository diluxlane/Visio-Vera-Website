#!/usr/bin/env bash
# Fix pass for the Visio Vera recreation, run inside a Codespace of the repo.
# 1. downloads any media file the first pass missed, with retries
# 2. regenerates the 700px variant wherever it is missing
# 3. removes the leftover language-menu script from the privacy page
# 4. commits and pushes
set -euo pipefail

SITE="https://visio-vera.com"
SLUGS="real-estate drone restaurants cars-and-motorbikes yachts-and-boats events-and-weddings corporate-video dental-clinics"
REPO_DIR="${1:-$(pwd)}"
WORK="$(mktemp -d)"
echo "== work $WORK repo $REPO_DIR"

echo "== 1/4 fetching pages for the asset list"
cd "$WORK"
curl -fsSL "$SITE/en/" -o home.html
for s in $SLUGS; do mkdir -p "$s"; curl -fsSL "$SITE/en/$s/" -o "$s/index.html"; done
curl -fsSL "$SITE/privatnost.html" -o privatnost.html

echo "== 2/4 fetching missing media"
cat > fix_media.py <<'PY'
import json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
BASE = "https://visio-vera.com/"
REPO = os.environ["REPO_DIR"]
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
slugs = set()
def walk(v):
    if isinstance(v, str):
        if 2 <= len(v) <= 60 and " " not in v: slugs.add(v)
    elif isinstance(v, list):
        for x in v: walk(x)
    elif isinstance(v, dict):
        for x in v.values(): walk(x)
for k in ("REELS", "PROJ", "GAL", "GALSTACK", "GALFOLD", "EVID", "LOGOS", "BR", "DENT", "LD"):
    walk(decls.get(k))
cands = set()
for s in slugs:
    for pref, ext in (("img", ".jpg"), ("thumb", ".jpg"), ("poster", ".jpg"), ("video", ".mp4"), ("logos-m", ".png")):
        cands.add(f"media/{pref}/{s}{ext}")
    for pre in ("reel-", "dn-"):
        cands.add(f"media/video/{pre}{s}.mp4")
        cands.add(f"media/poster/{pre}{s}.jpg")
        cands.add(f"media/thumb/{pre}{s}.jpg")
for m in re.finditer(r'\.\./media/([A-Za-z0-9_\-/]+\.(?:jpg|png|mp4|woff2|css|js|txt))', html):
    cands.add("media/" + m.group(1))

missing = [c for c in sorted(cands) if not os.path.exists(os.path.join(REPO, c))]
print("candidates", len(cands), "missing locally", len(missing))

def head(u):
    for _ in range(3):
        r = subprocess.run(["curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}", "-I", "--max-time", "25", BASE + u],
                           capture_output=True, text=True)
        if r.stdout.strip() == "200": return True
        time.sleep(2)
    return False

def get(u):
    dst = os.path.join(REPO, u)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for _ in range(3):
        r = subprocess.run(["curl", "-fsSL", "--max-time", "120", "-o", dst, BASE + u], capture_output=True)
        if r.returncode == 0 and os.path.getsize(dst) > 0: return True
        time.sleep(2)
    return False

with ThreadPoolExecutor(max_workers=6) as ex:
    ok = [u for u, good in zip(missing, ex.map(head, missing)) if good]
print("exist on the original:", len(ok))
with ThreadPoolExecutor(max_workers=4) as ex:
    got = list(ex.map(get, ok))
print("downloaded:", sum(1 for g in got if g), "failed:", sum(1 for g in got if not g))
open("downloaded.txt", "w").write("\n".join(u for u, g in zip(ok, got) if g))
PY
REPO_DIR="$REPO_DIR" python3 fix_media.py

echo "== 3/4 regenerating missing 700px variants and fixing the privacy page"
cat > fix_rest.py <<'PY'
import glob, os, pathlib, sys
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

p = pathlib.Path(REPO) / "privatnost.html"
t = p.read_text(encoding="utf-8")
lines = t.split("\n")
kept = [l for l in lines if ".langsw" not in l]
if len(kept) != len(lines):
    p.write_text("\n".join(kept), encoding="utf-8")
print("privacy page language script lines removed:", len(lines) - len(kept))
PY
REPO_DIR="$REPO_DIR" python3 fix_rest.py

echo "== 4/4 committing"
cd "$REPO_DIR"
git add -A
git -c user.name="Dilux Lane" -c user.email="$(git config user.email)" commit -q -m "Fill in media the first pass missed, regenerate their 700px variants, drop the leftover language-menu script on the privacy page"
git push origin HEAD
echo "== done: $(git log --oneline -1)"
echo "== media files: $(find media -type f | wc -l) ; size: $(du -sh --exclude=.git . | cut -f1)"
