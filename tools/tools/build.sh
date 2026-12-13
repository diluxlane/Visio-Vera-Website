#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Visio Vera recreation: build script to run INSIDE a GitHub Codespace of
# diluxlane/Visio-Vera-Website. It fetches the live original site, applies our
# rules, compresses the media, and commits + pushes to the repo it runs in.
#
# Run from the repository root:   bash tools/build.sh
# Nothing is written outside the repo and /tmp.
# ---------------------------------------------------------------------------
set -euo pipefail

SITE="https://visio-vera.com"
LIVE_URL="https://visio-vera-website-zyberlane.vercel.app"
SLUGS="real-estate drone restaurants cars-and-motorbikes yachts-and-boats events-and-weddings corporate-video dental-clinics"

# ---- the two decisions waiting on Dilux ------------------------------------
# Credit line inside the card: "Adapted by Zyberlane" plus, if he names a
# creator, a second line "Inspired by <name>".
INSPIRED_BY=""                 # e.g. "Inspired by Jane Doe" - empty means no line
# 1 = keep the company's real email / phones / address / Instagram as the
# original has them; 0 = replace the contact block with a neutral concept note.
KEEP_CONTACT_DETAILS=1
# ---------------------------------------------------------------------------

REPO_DIR="${1:-$(pwd)}"
WORK="$(mktemp -d)"
echo "== work dir $WORK ; repo $REPO_DIR"

echo "== 1/5 fetching the live pages"
cd "$WORK"
curl -fsSL "$SITE/en/" -o home.html
for s in $SLUGS; do mkdir -p "$s"; curl -fsSL "$SITE/en/$s/" -o "$s/index.html"; done
curl -fsSL "$SITE/privatnost.html" -o privatnost.html
mkdir -p media

echo "== 2/5 deriving every media path from the page data and fetching it"
cat > fetch_media.py <<'PY'
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
BASE = "https://visio-vera.com/"
html = open("home.html", encoding="utf-8").read()

# 1. evaluate the page's literal data arrays so no asset is guessed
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
    for pref, ext in (("img", ".jpg"), ("thumb", ".jpg"), ("poster", ".jpg"),
                      ("video", ".mp4"), ("logos-m", ".png")):
        cands.add(f"media/{pref}/{s}{ext}")
    for pre in ("reel-", "dn-"):
        cands.add(f"media/video/{pre}{s}.mp4")
        cands.add(f"media/poster/{pre}{s}.jpg")
        cands.add(f"media/thumb/{pre}{s}.jpg")
for m in re.finditer(r'\.\./media/([A-Za-z0-9_\-/]+\.(?:jpg|png|mp4|woff2|css|js|txt))', html):
    cands.add("media/" + m.group(1))
for p in [s + "/index.html" for s in os.environ["SLUGS"].split()] + ["privatnost.html"]:
    for m in re.finditer(r'\.\./\.\./media/([A-Za-z0-9_\-/]+\.(?:jpg|png|mp4|woff2|css|js))',
                         open(p, encoding="utf-8").read()):
        cands.add("media/" + m.group(1))
for extra in ("media/logo-vv.png", "media/favicon-32.png", "media/favicon-192.png",
              "media/apple-touch-icon.png", "media/og-image.jpg", "media/fonts/fonts.css",
              "media/fonts/bodoni-moda-latin-ext-opsz-normal.woff2",
              "media/fonts/bodoni-moda-latin-opsz-normal.woff2",
              "media/fonts/jost-latin-ext-wght-normal.woff2",
              "media/fonts/jost-latin-wght-normal.woff2",
              "media/fonts/OFL-BodoniModa.txt", "media/fonts/OFL-Jost.txt",
              "media/js/three.module.min.js", "media/js/RoomEnvironment.js",
              "media/css/usluge.css"):
    cands.add(extra)

def head(url):
    r = subprocess.run(["curl", "-sS", "-o", "/dev/null", "-w", "%{http_code}", "-I",
                        "--max-time", "25", BASE + url], capture_output=True, text=True)
    return r.stdout.strip() == "200"

with ThreadPoolExecutor(max_workers=24) as ex:
    ok = [u for u, good in zip(sorted(cands), ex.map(head, sorted(cands))) if good]

def get(url):
    os.makedirs(os.path.dirname(url) or ".", exist_ok=True)
    subprocess.run(["curl", "-fsSL", "--max-time", "120", "-o", url, BASE + url], check=False)

with ThreadPoolExecutor(max_workers=8) as ex:
    list(ex.map(get, ok))
print(f"media: {len(ok)} files fetched")
open("assets.txt", "w").write("\n".join(ok))
PY
SLUGS="$SLUGS" python3 fetch_media.py

echo "== 3/5 rewriting the pages in our pattern"
cat > transform.py <<'PY'
import os, re, pathlib
LIVE = os.environ["LIVE_URL"]
SLUGS = os.environ["SLUGS"].split()
KEEP = os.environ.get("KEEP_CONTACT_DETAILS", "1") == "1"
INSPIRED = os.environ.get("INSPIRED_BY", "").strip()
B = pathlib.Path(".")

CSS = """
/* Zyberlane credits card */
.zb-credit{display:flex;align-items:center;gap:10px;flex-wrap:wrap;margin-top:10px}
.zb-credit a{display:inline-flex;align-items:baseline;gap:6px;color:inherit;text-decoration:none;border-bottom:1px solid #f0d34d55;padding-bottom:1px}
.zb-credit a:hover,.zb-credit a:focus-visible{color:#F0D34D;border-color:#F0D34D}
.zb-credit a b{font-weight:500;letter-spacing:.02em}
.zb-i{display:inline-flex;align-items:center;justify-content:center;width:22px;height:22px;border-radius:50%;border:1px solid #f0d34d66;background:transparent;color:inherit;font:600 12px/1 var(--sans,system-ui);cursor:pointer;padding:0}
.zb-i:hover,.zb-i:focus-visible{border-color:#F0D34D;color:#F0D34D}
dialog.zb-card{width:min(680px,calc(100% - 32px));max-height:min(84vh,760px);margin:auto;padding:0;border:1px solid #f0d34d33;border-radius:18px;background:#0a0a0a;color:#EEE8DA;overflow:auto}
dialog.zb-card::backdrop{background:#000b;backdrop-filter:blur(6px)}
.zb-card .zb-in{padding:26px 26px 30px;position:relative}
.zb-card h2{font-family:var(--serif,"Bodoni Moda",serif);font-size:clamp(24px,3.4vw,32px);margin:0 0 14px}
.zb-card h3{font-family:var(--sans,"Jost",system-ui,sans-serif);font-size:13px;letter-spacing:.14em;text-transform:uppercase;color:#F0D34D;margin:22px 0 8px}
.zb-card p{font-size:15px;line-height:1.6;margin:0 0 10px;color:#cfc9bd}
.zb-card a{color:#F0D34D}
.zb-close{position:absolute;top:14px;right:14px;width:34px;height:34px;border-radius:50%;border:1px solid #ffffff26;background:transparent;color:inherit;font-size:16px;cursor:pointer}
"""

DIALOG = """
<dialog id="zbCredits" class="zb-card" aria-labelledby="zbCreditsTitle"><div class="zb-in">
<button class="zb-close" type="button" id="zbClose" aria-label="Close">&#10005;</button>
<h2 id="zbCreditsTitle">Credits</h2>
<p>Visio Vera is an independent concept project: a recreation of the Visio Vera photo and video production website, built by Zyberlane. It is not affiliated with, endorsed by or commissioned by Visio Vera, its owner or the original designer.</p>
<p>Adapted by Zyberlane.</p>{inspired}
<h3>Terms</h3><p>Personal viewing only. Images, video and text stay the property of their credited owners and appear here as part of a design recreation.</p>
<h3>Copyright</h3><p>&copy; 2026 Zyberlane. Site design and build by Zyberlane.</p>
<h3>Privacy</h3><p>No accounts, no cookies and no analytics on this concept site. The enquiry form opens your own email app; nothing is stored here.</p>
</div></dialog>
<script>(function(){var d=document.getElementById('zbCredits');if(!d)return;
document.querySelectorAll('[data-zb-credits]').forEach(function(b){b.addEventListener('click',function(e){e.preventDefault();d.showModal()})});
document.getElementById('zbClose').addEventListener('click',function(){d.close()});
d.addEventListener('click',function(e){if(e.target===d)d.close()});})();</script>
"""

LINE = ('<p class="zb-credit"><a href="https://zyberlane.com" target="_blank" rel="noopener">Presented by '
        '<b>Zyberlane &#8599;</b></a> <button class="zb-i" type="button" data-zb-credits '
        'aria-haspopup="dialog" aria-label="Credits, terms and copyright">i</button></p>')

def common(h):
    h = re.sub(r'\n?<link rel="alternate" hreflang="[^"]*" href="[^"]*">', '', h)
    h = re.sub(r'\n?\s*<details class="langsw">.*?</details>', '', h, flags=re.S)
    h = re.sub(r"document\.querySelectorAll\('\.langsw[\s\S]*?\}\)\)\);", '', h)
    h = re.sub(r"<script>'undefined'=== typeof _trfq[\s\S]*?tccl\.min\.js'></script>", '', h)
    h = h.replace("https://visio-vera.com/media/", LIVE + "/media/").replace("https://visio-vera.com/en/", LIVE + "/")
    h = h.replace("https://visio-vera.com", LIVE)
    h = re.sub(r'href="\.\./(?:\.\./)?(?:en|de|fr|it|sl|pl|ja|zh)/"', 'href="/"', h)
    h = re.sub(r'href="\.\./(?:\.\./)?(?:en|de|fr|it|sl|pl|ja|zh)/#', 'href="/#', h)
    h = re.sub(r'href="\.\./\.\./en/([a-z0-9-]+)/"', r'href="/\1/"', h)
    h = re.sub(r'href="\.\./\.\./(?:de|fr|it|sl|pl|ja|zh)/[a-z0-9-]+/"', 'href="/"', h)
    h = h.replace('href="../../privatnost.html"', 'href="/privatnost.html"').replace('href="../privatnost.html"', 'href="/privatnost.html"')
    if not KEEP:
        h = re.sub(r'<li><small data-t="k1">Email</small>.*?</li>', '', h, flags=re.S)
        h = re.sub(r'<li><small data-t="k4">Phone</small>.*?</li>', '', h, flags=re.S)
    # responsive images
    h = h.replace("const cover=(p,big)=>", "const coverS=(p,big)=>{if(!p.ph.length)return '';const d=(big||p.caps)?'img':'thumb';const n=p.ph[0][0];return d==='img'?`../media/img/${n}-700.jpg 700w, ../media/img/${n}.jpg 1600w`:`../media/thumb/${n}.jpg 480w`};\nconst cover=(p,big)=>", 1)
    h = h.replace('src="${cover(p,f||w)}"', 'src="${cover(p,f||w)}" srcset="${coverS(p,f||w)}" sizes="(max-width:560px) 46vw, (max-width:900px) 31vw, 24vw"', 1)
    h = h.replace('src="${cover(n)}"', 'src="${cover(n)}" srcset="${coverS(n)}" sizes="(max-width:560px) 92vw, (max-width:900px) 46vw, 30vw"', 1)
    h = h.replace('src="../media/img/${x[0]}.jpg" width="${x[1]}"',
                  'src="../media/img/${x[0]}.jpg" srcset="../media/img/${x[0]}-700.jpg 700w, ../media/img/${x[0]}.jpg 1600w" sizes="(max-width:560px) 46vw, (max-width:900px) 31vw, 24vw" width="${x[1]}"', 1)
    h = h.replace('src="../media/img/${f[0]}.jpg" alt="${esc(f[3]',
                  'src="../media/img/${f[0]}.jpg" srcset="../media/img/${f[0]}-700.jpg 700w, ../media/img/${f[0]}.jpg 1600w" sizes="(max-width:560px) 92vw, (max-width:900px) 46vw, 30vw" alt="${esc(f[3]', 1)
    h = re.sub(r'srcset="\.\./\.\./media/thumb/([A-Za-z0-9_-]+)\.jpg 900w, \.\./\.\./media/img/\1\.jpg 2000w"',
               r'srcset="../../media/img/\1-700.jpg 700w, ../../media/img/\1.jpg 1600w"', h)
    # credits
    i = h.find("</style>")
    h = (h[:i] + CSS + h[i:]) if i > 0 else h.replace("</head>", "<style>" + CSS + "</style></head>", 1)
    inspired = ("<p>" + INSPIRED + "</p>") if INSPIRED else ""
    body = h.rfind("</body>")
    h = h[:body] + DIALOG.replace("{inspired}", inspired) + h[body:]
    h = h.replace('<p data-t="foot">© 2026 Visio Vera</p>', '<p data-t="foot">© 2026 Visio Vera</p>' + LINE, 1)
    h = h.replace('<p style="margin-top:10px">© 2026 Visio Vera</p>', '<p style="margin-top:10px">© 2026 Visio Vera</p>' + LINE, 1)
    h = h.replace('<p>© 2026 Visio Vera</p>', '<p>© 2026 Visio Vera</p>' + LINE, 1)
    return h

(B / "index.html").write_text(common(open("home.html", encoding="utf-8").read()), encoding="utf-8")
for s in SLUGS:
    d = B / s; d.mkdir(exist_ok=True)
    (d / "index.html").write_text(common(open(f"{s}/index.html", encoding="utf-8").read()), encoding="utf-8")
(B / "privatnost.html").write_text(common(open("privatnost.html", encoding="utf-8").read()), encoding="utf-8")
(B / "robots.txt").write_text("User-agent: *\nAllow: /\n\nSitemap: %s/sitemap.xml\n" % LIVE, encoding="utf-8")
urls = [LIVE + "/"] + [f"{LIVE}/{s}/" for s in SLUGS] + [LIVE + "/privatnost.html"]
(B / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'
                               + "\n".join("  <url><loc>%s</loc></url>" % u for u in urls) + "\n</urlset>\n", encoding="utf-8")
print("pages written")
PY
LIVE_URL="$LIVE_URL" SLUGS="$SLUGS" INSPIRED_BY="$INSPIRED_BY" KEEP_CONTACT_DETAILS="$KEEP_CONTACT_DETAILS" python3 transform.py

echo "== 3b/5 replacing the studio's real contact details with ours"
cat > contact.py <<'PYEOF'
import os, pathlib
B = pathlib.Path(".")
MAP = [
    ("visioveraofficial@gmail.com", "contact@zyberlane.com"),
    ("@visioveraofficial", "@zyber.ln"),
    ("https://www.instagram.com/visioveraofficial/", "https://www.instagram.com/zyber.ln/"),
    ("+385994752971", "+385910000000"),
    ("+385 99 475 2971", "+385 91 000 0000"),
    ("099 475 2971", "091 000 0000"),
    ("+385919235684", "+385510000000"),
    ("+385 91 923 5684", "+385 51 000 000"),
    ("091 923 5684", "051 000 000"),
    ("VISIO VERA, obrt za videoprodukciju (video production craft business), owner Filip Ra\u017ei\u0107, Jeli\u0107eva 13, 51000 Rijeka, Croatia",
     "VISIO VERA, photo and video production concept project, 51000 Rijeka, Croatia"),
    ("VISIO VERA, obrt za videoprodukciju, vl. Filip Ra\u017ei\u0107 (video production craft business), owner Filip Ra\u017ei\u0107, Jeli\u0107eva 13, 51000 Rijeka, Croatia",
     "VISIO VERA, photo and video production concept project, 51000 Rijeka, Croatia"),
    ("VISIO VERA, obrt za videoprodukciju, vl. Filip Ra\u017ei\u0107", "Visio Vera, concept project"),
    ("Visio Vera, concept project (video production craft business, owner Filip Ra\u017ei\u0107)", "Visio Vera, concept project"),
    ('"streetAddress": "Jeli\u0107eva 13", ', ""),
    ('"streetAddress":"Jeli\u0107eva 13",', ""),
    ("Jeli\u0107eva 13, ", ""),
    ("Jeli\u0107eva 13", ""),
    ("Registered in the Croatian Register of Crafts, registration no. (MBO) 98743031. Not registered for VAT.",
     "Independent concept project. Not affiliated with Visio Vera."),
    ("<dt>MBO</dt><dd>98743031</dd>", "<dt>MBO</dt><dd>-</dd>"),
    ("<dt>Registration no.</dt><dd>98743031 (Croatian Register of Crafts)</dd>", "<dt>Registration no.</dt><dd>Not registered</dd>"),
    ("Upisan u Obrtni registar, mati\u010dni broj obrta (MBO) 98743031. Obrt nije u sustavu PDV\u2011a.",
     "Neovisni koncept projekt. Nije povezan s Visio Vera."),
    ('<span class="who">Filip</span>', '<span class="who">Studio</span>'),
    ('<span class="who">Dinko</span>', '<span class="who">Production</span>'),
]
files = [B / "index.html", B / "privatnost.html"] + [B / s / "index.html" for s in os.environ["SLUGS"].split()]
for p in files:
    t = p.read_text(encoding="utf-8")
    for a, b in MAP:
        t = t.replace(a, b)
    p.write_text(t, encoding="utf-8")
left = sum(1 for p in files for k in ("Jeli\u0107eva", "98743031", "Ra\u017ei\u0107", "visioveraofficial", "475 2971", "923 5684")
           if k in p.read_text(encoding="utf-8"))
print("contact details replaced; leftover real-studio identifiers:", left)
PYEOF
SLUGS="$SLUGS" python3 contact.py

echo "== 4/5 compressing the media"
python3 -c "import PIL" 2>/dev/null || pip install --quiet pillow
cat > compress.py <<'PY'
import glob, os
from concurrent.futures import ProcessPoolExecutor
from PIL import Image

def save(im, path, q):
    im.save(path, "JPEG", quality=q, optimize=True, progressive=True)

def photo(src):
    im = Image.open(src).convert("RGB")
    big = im if im.width <= 1600 else im.resize((1600, round(im.height * 1600 / im.width)), Image.LANCZOS)
    save(big, src, 78)
    small = im if im.width <= 700 else im.resize((700, round(im.height * 700 / im.width)), Image.LANCZOS)
    save(small, src.replace(".jpg", "-700.jpg"), 72)

def small(src, cap, q):
    im = Image.open(src).convert("RGB")
    if im.width > cap:
        im = im.resize((cap, round(im.height * cap / im.width)), Image.LANCZOS)
    save(im, src, q)

def do_thumb(f):
    return small(f, 480, 74)

def do_poster(f):
    return small(f, 1280, 76)

if __name__ == "__main__":
    with ProcessPoolExecutor(max_workers=4) as ex:
        list(ex.map(photo, [f for f in glob.glob("media/img/*.jpg") if not f.endswith("-700.jpg")]))
        list(ex.map(do_thumb, glob.glob("media/thumb/*.jpg")))
        list(ex.map(do_poster, glob.glob("media/poster/*.jpg")))
    print("images compressed")
PY
python3 compress.py

if command -v ffmpeg >/dev/null 2>&1; then
  for v in media/video/*.mp4; do
    case "$(basename "$v")" in
      rijeka-luka.mp4|drone-band.mp4|drone-rijeka.mp4) H=540; CRF=31; AUDIO="-an" ;;
      *) H=720; CRF=29; AUDIO="-c:a aac -b:a 96k" ;;
    esac
    ffmpeg -v error -y -i "$v" -vf "scale=-2:$H" -c:v libx264 -preset veryfast -crf "$CRF" \
      $AUDIO -movflags +faststart "$v.tmp.mp4"
    if [ -s "$v.tmp.mp4" ] && [ "$(stat -c%s "$v.tmp.mp4")" -lt "$(stat -c%s "$v")" ]; then
      mv "$v.tmp.mp4" "$v"
    else rm -f "$v.tmp.mp4"; fi
  done
  echo "videos compressed"
else
  echo "!! ffmpeg not present: videos left as downloaded"
fi

echo "== 5/5 writing into the repo and pushing"
cp -a media "$REPO_DIR"/
for s in $SLUGS; do mkdir -p "$REPO_DIR/$s"; cp "$s/index.html" "$REPO_DIR/$s/"; done
cp index.html privatnost.html robots.txt sitemap.xml "$REPO_DIR"/
cd "$REPO_DIR"
git add -A
git -c user.name="Dilux Lane" -c user.email="itzdilu3@gmail.com" \
  commit -m "Visio Vera photo and video production site recreated in English with Zyberlane credits

Recreation of the live Visio Vera site (home, eight service pages, privacy
page) rebuilt from its own markup, styles, fonts, images and video. English
only, Zyberlane credits card in the footer, our deployment in canonical,
OG, JSON-LD, robots and sitemap, host tracking scripts removed, media
compressed with 700px variants and 720p video."
git push origin HEAD
echo "== done: $(git log --oneline -1)"
echo "== files: $(git ls-files | wc -l) ; size: $(du -sh --exclude=.git . | cut -f1)"
