---
name: site-audit
description: Audit the built website the way visitors and search engines see it — page speed (Lighthouse), accessibility (axe, keyboard, zoom), SEO and social sharing tags, broken links, and security headers. Run before announcing the site, after changes to its layout, head, images or fonts, in a full housekeeping pass, or when asked for an audit.
---

# Site audit

Housekeeping reviews the code; this audit measures the built site. Run
it before announcing the site, after a change to the layout, the
`<head>`, images, fonts or scripts loaded on every page, in a full
housekeeping pass, and when asked.

Fix a finding when the fix stays inside the change you are making.
Anything else becomes one issue per problem ("Tracking work in GitHub
issues" in the `guidelines` skill). In a full housekeeping pass, fix
nothing: each finding becomes an issue ("Filing issues" in the
`housekeeping` skill).

## Run the tools

Build the site and serve the build in the background, with the commands
under "Website" in the `project` skill. Stop the server afterwards.

```sh
sh .agents/skills/site-audit/audit.sh pages <local url> <build folder> [skip...]
node .agents/skills/site-audit/seo-check.mjs <build folder> [skip...]
sh .agents/skills/site-audit/audit.sh links <local url>
sh .agents/skills/site-audit/audit.sh headers <live url>
```

- `pages` runs Lighthouse (mobile and desktop) and pa11y on every page
  but redirect stubs, and lists what fails. A Lighthouse score below the
  aim (90 for performance and best practices, 100 for accessibility and
  SEO) is a warning, not a failure, as local scores differ from run to
  run: read the audits it lists. A 404 or `noindex` page gets none for
  its SEO score. A skip is the start of a path in the build with no real
  pages, as for `.agents/skills/site-audit/seo-check.mjs`. pa11y waits
  a second after each page loads; when the site's animations take
  longer, set `PA11Y_WAIT` (milliseconds) and say why in the `project`
  skill.
- Headers come from the host: check them on the live site or a preview
  deploy. Local Lighthouse scores also lack the host's compression and
  CDN: for real numbers, run `pages` on a preview deploy.

## Check by hand

Tools find about a third of the problems.

- **Keyboard only:** every link, button and field is reachable in a
  sensible order, focus is visible, menus and dialogs work with the
  keyboard, Escape included.
- **Zoom to 200% and a 320px width:** nothing is cut off or overlaps, and
  nothing scrolls sideways.
- **Dark mode, reduced motion, no JavaScript:** contrast holds, and
  everything shows.
- **Meaning:** headings in order, link text that makes sense alone, `alt`
  text that says what an image shows (empty when decorative), form
  errors that say what to fix.
- **Search and sharing:** `robots.txt` points to the sitemap. Titles and
  descriptions say what the page offers. The `og:image` is 1200×630 and
  readable when small (https://www.opengraph.xyz). JSON-LD, if any,
  passes https://validator.schema.org.
- **Addresses:** each other domain or subdomain of the site redirects to
  the one canonical `https://` address, and each redirect the site sets
  up ends in a 200.

## Report

A table of Lighthouse scores per page and device, then the findings by
check, each with the page, what is wrong and why it matters. Say what
you fixed, which issues you opened, and what needs a decision.
