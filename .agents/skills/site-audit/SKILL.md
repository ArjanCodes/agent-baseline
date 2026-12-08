---
name: site-audit
description: Audit the built website the way visitors and search engines see it — page speed (Lighthouse), accessibility (axe, keyboard, zoom), SEO and social sharing tags, broken links, and security headers. Run before announcing the site, after changes to its layout, head, images or fonts, in a full housekeeping pass, or when asked for an audit.
---

# Site audit

Housekeeping reviews the code; this audit measures the built site. It's
slower (build, serve, run tools on every page), so it isn't part of every
change. Run it:

- before announcing the site or after a larger visible change,
- after changes to the layout, the `<head>`, images, fonts or scripts
  loaded on every page,
- in a full housekeeping pass,
- when asked for an audit.

Fix what's small and clearly better. Anything bigger becomes an issue (see
"Tracking work in GitHub issues" in the `guidelines` skill), one per
problem. In a full housekeeping pass, fix nothing: every finding becomes
an issue, as "Filing issues" in the `housekeeping` skill says.

## Setup

Build the site and serve the build the way the host does, with the
commands under "Website" in the `project` skill, and keep tool output in a
temp folder, not the repo.

Run the server in the background and stop it afterwards. The examples
below use `http://localhost:4321` and a build in `dist/`: use your own.
Check every page. Skip the 404 page in the SEO check; check it in the
others.

## The checks

### 1. Speed and overall scores: Lighthouse

On every page, for mobile (the default; it's what Google ranks on) and
desktop:

```sh
npx -y lighthouse@12 http://localhost:4321/ --quiet \
  --chrome-flags="--headless=new" --output=json --output-path=home.json
# add --preset=desktop for the desktop run
```

Aim for 90+ in performance and best practices, and 100 in accessibility
and SEO. Read the failing audits, not just the scores:

- **Images:** modern formats (WebP, AVIF), sizes that match how they're
  shown, `width` and `height` set, `loading="lazy"` below the fold.
- **Render-blocking CSS and fonts:** font files loaded on pages that don't
  use them, a missing `font-display: swap`, a late LCP element (it should
  be in the HTML, not added by JavaScript).
- **JavaScript:** scripts a page loads but doesn't use, and third-party
  scripts that block the page.

Local scores run without the host's compression and CDN. For real-world
numbers, run Lighthouse on a preview deploy or on the live site.

### 2. Accessibility: axe and by hand

Lighthouse runs only some of axe's rules. Run all of them, plus
HTML_CodeSniffer, with pa11y on every page:

```sh
# PUPPETEER_EXECUTABLE_PATH is the Chrome on this machine: the path below
# on macOS; on Linux $(command -v google-chrome chromium | head -n 1)
PUPPETEER_EXECUTABLE_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  npx -y pa11y@9 --runner axe --runner htmlcs --wait 1000 \
  --reporter json http://localhost:4321/ > home.json
node -e 'for (const i of require("./home.json"))
  if (!i.runnerExtras?.needsFurtherReview)
    console.log(i.runner, i.code, i.selector)'
```

pa11y reports axe's "needs review" results as errors (see Gotchas); the
filter leaves only real failures.

Tools catch about a third of the problems, so also check by hand:

- **Keyboard only:** Tab through each page: every link, button and form
  field reachable in a sensible order, focus visible, menus and dialogs
  usable with the keyboard (Escape too).
- **Zoom to 200% and 320px width:** nothing cut off or overlapping, no
  sideways scrolling.
- **Both colour schemes, reduced motion, no JavaScript:** contrast holds in
  dark mode; everything shows with reduced motion and without JavaScript.
- **Meaning:** one `<h1>` per page, headings in order, link text that makes
  sense on its own ("See all courses", not "click here"), `alt` that says
  what an image shows (empty when decorative), form errors that say what
  to fix.

### 3. SEO and sharing

```sh
node .agents/skills/site-audit/seo-check.mjs dist
```

It checks every built page for a title, a description of 50–160
characters, unique titles and descriptions, a canonical URL, Open Graph
tags, exactly one `<h1>`, `lang` on `<html>`, and that the sitemap lists
every indexed page and leaves out the `noindex` ones. A folder in the
build that holds no real pages goes after the build folder, to skip it
(`seo-check.mjs dist vendor/`). Then by hand:

- `robots.txt` exists and points to the sitemap.
- Titles and descriptions read well and say what the page offers: they're
  what people see in search results.
- The share preview looks right: an `og:image` of 1200×630, readable when
  small. Paste a URL into https://www.opengraph.xyz to see it.
- Structured data (JSON-LD), if any, passes https://validator.schema.org.

### 4. Broken links

```sh
npx -y linkinator@6 http://localhost:4321/ --recurse \
  --skip "^(?!http://localhost)"
```

Then once without `--skip` to check outbound links too. A redirect the
site sets up should end in a 200.

### 5. Security headers and HTTPS

Headers come from the host, so check the live site or a preview deploy,
not the local one:

```sh
curl -sI https://<the live site>/
```

Look for `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`,
`Referrer-Policy`, `Permissions-Policy`, `X-Frame-Options` and a
`Content-Security-Policy` (at least `frame-ancestors 'none'`). `http://`
and every other domain or subdomain the site has should redirect to the
one canonical `https://` address. https://securityheaders.com gives a
quick grade.

## Gotchas

- **pa11y and "needs review":** pa11y lists axe's _incomplete_ results
  (`needsFurtherReview: true`) as errors, mostly colour contrast axe can't
  measure. Filter them out as above; check a doubtful one by hand.
- **axe's own CLI** (`@axe-core/cli`) fails when its ChromeDriver doesn't
  match the installed Chrome. pa11y with `PUPPETEER_EXECUTABLE_PATH`
  avoids that.

## Report

A short table of Lighthouse scores per page (mobile and desktop), then the
findings grouped by check, each with the page, what's wrong and why it
matters. Say what you fixed, which issues you opened, and what needs a
decision.
