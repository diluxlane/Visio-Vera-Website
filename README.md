# Visio Vera — photo and video production website

A recreation of the Visio Vera website: a single-page site for a photo and video production studio in Rijeka, Croatia, with a WebGL gold wordmark in the hero and the footer, a line-of-business switcher, a filterable portfolio wall with project dialogs, a reel rail, a dental-clinic reel row, a drone band, a services list, a process list, a client-logo marquee and an enquiry form, plus eight service pages and a privacy page.

**Live:** https://visio-vera-website-zyberlane.vercel.app

![Hero](screenshot-hero.png)

## Source and credit

- Rebuilt from the live public site `visio-vera.com` (home page, the eight service pages and the privacy page), captured asset by asset: markup, inline CSS, the inline JavaScript, the self-hosted Bodoni Moda and Jost fonts, the three.js module, and every photo, thumbnail, poster and video the site serves.
- Adapted by Zyberlane. This is an independent concept project, not affiliated with, endorsed by or commissioned by Visio Vera, its owner or the original designer.
- The studio name, copy, photography, video, client logos and contact details are kept from the original as part of the recreation.

## What changed from the original

- **English only.** The nine-language switcher is removed from the header and its menu logic is gone, along with the hreflang alternates. The page's own bilingual strings stay as they were, resolving to English.
- **Our credits card.** The footer carries "Presented by Zyberlane" linking to zyberlane.com and a small "i" that opens a card holding credits, terms, copyright and privacy, including the concept-project wording.
- **Our deployment.** Canonical, `og:url`, the JSON-LD URLs, `robots.txt` and `sitemap.xml` point at this deployment instead of the original domain.
- **Host artefacts removed.** The GoDaddy traffic and signals scripts are gone; nothing loads from outside this deployment except the original's own Instagram link.
- **URL shape.** The site is served from the root of this project (`/`, `/real-estate/`, `/drone/`, …) instead of the original's `/en/` prefix. Relative asset paths resolve exactly as before.

## Structure

```
index.html            home page
real-estate/ …        eight service pages, each an index.html
privatnost.html       privacy page
media/                img, thumb, poster, video, logos-m, fonts, js, css
robots.txt, sitemap.xml
```

## Notes

- The hero and footer wordmarks are drawn with three.js on a canvas; they need WebGL, and the code falls back to the static wordmark when WebGL is unavailable.
- No analytics, no cookies, no storage. The enquiry form opens the visitor's own email app, exactly as the original does.
