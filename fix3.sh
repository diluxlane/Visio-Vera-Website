#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
MAN=$(mktemp)
cat > "$MAN" <<'LIST'
media/img/au-alfa-giulia.jpg
media/img/au-alfa-motor.jpg
media/img/au-alfa-volan.jpg
media/img/au-bmw-e30.jpg
media/img/au-bmw-e36-felga.jpg
media/img/au-bmw-e46-felga.jpg
media/img/au-bmw-plavi.jpg
media/img/au-ducati-bok.jpg
media/img/au-ducati-more.jpg
media/img/au-ducati-spremnik.jpg
media/img/au-ducati-sprijeda.jpg
media/img/au-ducati.jpg
media/img/au-pfeifer-ppf.jpg
media/img/au-porsche-964.jpg
media/img/au-porsche-997.jpg
media/img/au-porsche-gt3.jpg
media/img/au-touareg-crveni.jpg
media/img/au-touareg-srebrni.jpg
media/img/au-yamaha.jpg
media/img/br-dental.jpg
media/img/buje-01.jpg
media/img/buje-02.jpg
media/img/buje-03.jpg
media/img/buje-04.jpg
media/img/buje-05.jpg
media/img/buje-06.jpg
media/img/buje-07.jpg
media/img/buje-08.jpg
media/img/buje-09.jpg
media/img/buje-10.jpg
media/img/buje-11.jpg
media/img/buje-12.jpg
media/img/dr-bazen-zrak.jpg
media/img/dr-brod.jpg
media/img/dr-obala.jpg
media/img/dr-rijeka.jpg
media/img/dr-terasa-more.jpg
media/img/dr-vrbnik.jpg
media/img/gorski-v2-01.jpg
media/img/gorski-v2-02.jpg
media/img/gorski-v2-03.jpg
media/img/gorski-v2-04.jpg
media/img/gorski-v2-05.jpg
media/img/gorski-v2-06.jpg
media/img/gorski-v2-07.jpg
media/img/gorski-v2-08.jpg
media/img/gorski-v2-09.jpg
media/img/gorski-v2-10.jpg
media/img/gorski-v2-11.jpg
media/img/gorski-v2-12.jpg
media/img/kostrena-01.jpg
media/img/kostrena-02.jpg
media/img/kostrena-03.jpg
media/img/kostrena-04.jpg
media/img/kostrena-05.jpg
media/img/kostrena-06.jpg
media/img/kostrena-07.jpg
media/img/kostrena-08.jpg
media/img/kostrena-09.jpg
media/img/kostrena-10.jpg
media/img/kostrena-11.jpg
media/img/kostrena-12.jpg
media/img/krk-v2-01.jpg
media/img/krk-v2-02.jpg
media/img/krk-v2-03.jpg
media/img/krk-v2-04.jpg
media/img/krk-v2-05.jpg
media/img/krk-v2-06.jpg
media/img/krk-v2-07.jpg
media/img/krk-v2-08.jpg
media/img/krk-v2-09.jpg
media/img/krk-v2-10.jpg
media/img/linardici-01.jpg
media/img/linardici-02.jpg
media/img/linardici-03.jpg
media/img/linardici-04.jpg
media/img/linardici-05.jpg
media/img/linardici-06.jpg
media/img/linardici-07.jpg
media/img/linardici-08.jpg
media/img/linardici-09.jpg
media/img/linardici-10.jpg
media/img/linardici-11.jpg
media/img/linardici-kuca-01.jpg
media/img/linardici-kuca-02.jpg
media/img/linardici-kuca-03.jpg
media/img/linardici-kuca-04.jpg
media/img/linardici-kuca-05.jpg
media/img/linardici-kuca-06.jpg
media/img/linardici-kuca-07.jpg
media/img/linardici-kuca-08.jpg
media/img/linardici-kuca-09.jpg
media/img/linardici-kuca-10.jpg
media/img/ljerka-v2-01.jpg
media/img/ljerka-v2-02.jpg
media/img/ljerka-v2-03.jpg
media/img/ljerka-v2-04.jpg
media/img/ljerka-v2-05.jpg
media/img/ljerka-v2-06.jpg
media/img/ljerka-v2-07.jpg
media/img/ljerka-v2-08.jpg
media/img/lovran-01.jpg
media/img/lovran-02.jpg
media/img/lovran-03.jpg
media/img/lovran-04.jpg
media/img/lovran-05.jpg
media/img/lovran-06.jpg
media/img/lovran-07.jpg
media/img/lovran-08.jpg
media/img/lovran-09.jpg
media/img/lovran-10.jpg
media/img/lovran-11.jpg
media/img/malinska-01.jpg
media/img/malinska-02.jpg
media/img/malinska-03.jpg
media/img/malinska-04.jpg
media/img/malinska-05.jpg
media/img/malinska-06.jpg
media/img/malinska-07.jpg
media/img/malinska-08.jpg
media/img/malinska-09.jpg
media/img/malinska-10.jpg
media/img/malinska-11.jpg
media/img/malinska-stan-01.jpg
media/img/malinska-stan-02.jpg
media/img/malinska-stan-03.jpg
media/img/malinska-stan-04.jpg
media/img/malinska-stan-05.jpg
media/img/malinska-stan-06.jpg
media/img/malinska-stan-07.jpg
media/img/malinska-stan-08.jpg
media/img/malinska-stan-09.jpg
media/img/malinska-stan-10.jpg
media/img/opatija-01.jpg
media/img/opatija-02.jpg
media/img/opatija-03.jpg
media/img/opatija-04.jpg
media/img/opatija-05.jpg
media/img/opatija-06.jpg
media/img/opatija-07.jpg
media/img/opatija-08.jpg
media/img/opatija-09.jpg
media/img/opatija-10.jpg
media/img/opatija-11.jpg
media/img/pobri-01.jpg
media/img/pobri-02.jpg
media/img/pobri-03.jpg
media/img/pobri-04.jpg
media/img/pobri-05.jpg
media/img/pobri-06.jpg
media/img/pobri-07.jpg
media/img/pobri-08.jpg
media/img/pobri-09.jpg
media/img/pobri-10.jpg
media/img/pobri-naslovna.jpg
media/img/ug-bc-koktel.jpg
media/img/ug-bc-mojito-sank.jpg
media/img/ug-bc-mojito.jpg
media/img/ug-bc-plamen.jpg
media/img/ug-bc-rezanje.jpg
media/img/ug-bc-rostilj.jpg
media/img/ug-bc-steak-crno.jpg
media/img/ug-bc-steak-daska.jpg
media/img/ug-bc-steak-dim.jpg
media/img/ug-bc-steak-file.jpg
media/img/ug-bc-steak-kost.jpg
media/img/ug-bc-steak-ploca.jpg
media/img/ug-bc-steak-tava.jpg
media/img/ug-bv-instagram.jpg
media/img/ug-bv-koktel.jpg
media/img/ug-bv-movia-more.jpg
media/img/ug-bv-movia.jpg
media/img/ug-bv-terasa.jpg
media/img/ug-bv-vino-led.jpg
media/img/ug-lk-burgeri.jpg
media/img/ug-lk-kruh.jpg
media/img/ug-lk-neon.jpg
media/img/ug-lk-piletina.jpg
media/img/ug-lk-plata-duga.jpg
media/img/ug-lk-plata.jpg
media/img/ug-lk-sendvici-stol.jpg
media/img/ug-lk-sendvici.jpg
media/img/ug-lk-stapici.jpg
media/img/ug-lk-stol.jpg
media/img/ug-lk-zalogaji-stol.jpg
media/img/ug-lk-zalogaji.jpg
media/img/ug-of-plata.jpg
media/img/ug-wc-bellini-boca.jpg
media/img/ug-wc-bellini-ruka.jpg
media/img/ug-wc-bellini-sank.jpg
media/img/ug-wc-bellini-tamno.jpg
media/img/ug-wc-bellini-tri.jpg
media/img/ug-wc-bellini.jpg
media/img/ug-wc-cepovi.jpg
media/img/ug-wc-chablis.jpg
media/img/ug-wc-cipriani-food.jpg
media/img/ug-wc-cipriani-kutije.jpg
media/img/ug-wc-pjenusci.jpg
media/img/ug-wc-poklon.jpg
media/img/ug-wc-rakije.jpg
media/img/ug-wc-tocenje.jpg
media/img/vj-buket-crkva.jpg
media/img/vj-crkva-detalj.jpg
media/img/vj-gosti.jpg
media/img/vj-izlazak.jpg
media/img/vj-kolaci.jpg
media/img/vj-kroz-luk.jpg
media/img/vj-ljubas-dekor.jpg
media/img/vj-ljubas-love.jpg
media/img/vj-ljubas-stol.jpg
media/img/vj-loza.jpg
media/img/vj-luk-poljubac.jpg
media/img/vj-more.jpg
media/img/vj-mr-mrs.jpg
media/img/vj-oltar.jpg
media/img/vj-ples-ulica.jpg
media/img/vj-podizanje.jpg
media/img/vj-pokloni.jpg
media/img/vj-prijateljice.jpg
media/img/vj-prstenje-jastuk.jpg
media/img/vj-setnja.jpg
media/img/vj-srca.jpg
media/img/vj-ulazak.jpg
media/img/vj-vidikovac.jpg
media/img/vj-vino.jpg
media/img/vj-zid-ruza.jpg
media/img/volosko-01.jpg
media/img/volosko-02.jpg
media/img/volosko-03.jpg
media/img/volosko-04.jpg
media/img/volosko-05.jpg
media/img/volosko-06.jpg
media/img/volosko-07.jpg
media/img/volosko-08.jpg
media/img/volosko-09.jpg
media/img/volosko-10.jpg
media/img/vrbnik-01.jpg
media/img/vrbnik-02.jpg
media/img/vrbnik-03.jpg
media/img/vrbnik-04.jpg
media/img/vrbnik-05.jpg
media/img/vrbnik-06.jpg
media/img/vrbnik-07.jpg
media/img/vrbnik-08.jpg
media/img/vrbnik-09.jpg
media/img/vrbnik-10.jpg
media/img/vrbnik-11.jpg
media/img/vrbnik-12.jpg
LIST
miss=0; fail=0
while read -r p; do
  [ -z "$p" ] && continue
  [ -f "$p" ] && continue
  mkdir -p "$(dirname "$p")"
  if curl -fsSL --max-time 90 "https://visio-vera.com/$p" -o "$p"; then miss=$((miss+1)); else echo "FAIL $p"; rm -f "$p"; fail=$((fail+1)); fi
done < "$MAN"
echo "downloaded: $miss  failed: $fail"
python3 - <<'PY'
import glob, os
from PIL import Image
made = 0
for f in glob.glob("media/img/*.jpg"):
    if f.endswith("-700.jpg"): continue
    s = f.replace(".jpg", "-700.jpg")
    if os.path.exists(s): continue
    im = Image.open(f).convert("RGB")
    s2 = im if im.width <= 700 else im.resize((700, round(im.height * 700 / im.width)), Image.LANCZOS)
    s2.save(s, "JPEG", quality=72, optimize=True, progressive=True); made += 1
print("variants:", made)
PY
git add -A
git -c user.name="Dilux Lane" -c user.email="$(git config user.email)" commit -q -m "Add the remaining gallery photos and their 700px variants" || echo "nothing to commit"
git push origin HEAD
echo "== done $(git log --oneline -1)"
