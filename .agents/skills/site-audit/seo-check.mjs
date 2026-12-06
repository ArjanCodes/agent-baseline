// Checks the built pages of a static site for the SEO and sharing tags
// every page needs. Run after a build, from the repository root:
//   node .agents/skills/site-audit/seo-check.mjs [build folder] [skip...]
// The build folder defaults to dist. Each skip is the start of a path in it
// that holds no real pages (a vendor folder, say).
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const [root = "dist", ...skips] = process.argv.slice(2);
const skip = (file) =>
  file === "404.html" || skips.some((start) => file.startsWith(start));
const pages = existsSync(root)
  ? readdirSync(root, { recursive: true })
      .filter((file) => file.endsWith(".html") && !skip(file))
      .sort()
  : [];
if (pages.length === 0) {
  console.log(`✗ no pages in ${root}/: build the site first`);
  process.exit(1);
}
const sitemap = readdirSync(root)
  .filter((file) => /^sitemap.*\.xml$/.test(file))
  .map((file) => readFileSync(join(root, file), "utf8"))
  .join("\n");

// Decode the entities a site generator writes, so lengths match what
// search results show.
const decode = (text) =>
  text
    .replaceAll("&quot;", '"')
    .replaceAll("&#39;", "'")
    .replaceAll("&lt;", "<")
    .replaceAll("&gt;", ">")
    .replaceAll("&amp;", "&");
// The value of `attribute` on the first `tag` that has `marker` (e.g.
// name="description"), whatever order the attributes are written in.
const attr = (html, tag, marker, attribute) => {
  const element = html.match(new RegExp(`<${tag}\\b[^>]*${marker}[^>]*>`))?.[0];
  return decode(
    element?.match(new RegExp(`\\b${attribute}="([^"]*)"`))?.[1] ?? "",
  );
};
const seen = { title: new Map(), description: new Map() };
let problems = 0;

if (!sitemap) {
  console.log(`✗ no sitemap in ${root}/: sitemap checks skipped\n`);
  problems++;
}

for (const file of pages) {
  const html = readFileSync(join(root, file), "utf8");
  if (html.includes('http-equiv="refresh"')) continue; // redirect stub
  const title = decode(html.match(/<title>([^<]*)<\/title>/)?.[1] ?? "");
  const description = attr(html, "meta", 'name="description"', "content");
  const canonical = attr(html, "link", 'rel="canonical"', "href");
  const noindex = attr(html, "meta", 'name="robots"', "content").includes(
    "noindex",
  );
  const issues = [];

  if (!title) issues.push("no <title>");
  if (description.length < 50 || description.length > 160)
    issues.push(`description is ${description.length} characters (50–160)`);
  if (!canonical) issues.push("no canonical URL");
  if (!html.includes('property="og:image"')) issues.push("no og:image");
  if (!html.includes('property="og:title"')) issues.push("no og:title");
  const h1s = (html.match(/<h1[\s>]/g) ?? []).length;
  if (h1s !== 1) issues.push(`${h1s} <h1> elements`);
  if (!/<html[^>]* lang="/.test(html)) issues.push("no lang on <html>");
  if (sitemap) {
    const inSitemap = sitemap.includes(`<loc>${canonical}</loc>`);
    if (noindex === inSitemap)
      issues.push(noindex ? "noindex but in sitemap" : "missing from sitemap");
  }

  for (const [key, value] of [
    ["title", title],
    ["description", description],
  ]) {
    // Pages kept out of search may share a title or description.
    if (noindex) continue;
    if (seen[key].has(value))
      issues.push(`same ${key} as ${seen[key].get(value)}`);
    else seen[key].set(value, file);
  }

  problems += issues.length;
  console.log(`${issues.length ? "✗" : "✓"} ${file}  ${title}`);
  for (const issue of issues) console.log(`    ${issue}`);
}

console.log(problems ? `\n${problems} problem(s)` : "\nNo problems found");
process.exitCode = problems ? 1 : 0;
