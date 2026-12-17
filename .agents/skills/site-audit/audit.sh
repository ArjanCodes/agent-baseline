#!/bin/sh
# Runs the site audit's tools and prints only what fails. Run from the
# repository root, with the build served at <url>.
#   sh .agents/skills/site-audit/audit.sh pages <url> <build folder> [skip...]
#     Lighthouse, mobile and desktop, and pa11y (axe and HTML_CodeSniffer)
#     on every page of the build, with one Lighthouse report per page and
#     device. Each skip is the start of a path in the build that holds no
#     real pages, as in seo-check.mjs. It leaves out redirect stubs. A
#     Lighthouse score below the aim (90 for performance and best
#     practices, 100 for accessibility and SEO) is a warning with the
#     audits behind it, not a failure: local scores differ from run to
#     run. 404.html and a noindex page get none for their SEO score.
#     pa11y waits PA11Y_WAIT milliseconds (1000) after a page loads, for a
#     site whose animations would still be running.
#   sh .agents/skills/site-audit/audit.sh links <url>
#     broken links: the site's own, then outbound ones
#   sh .agents/skills/site-audit/audit.sh headers <https:// live url>
#     security headers, and that http:// redirects to https://
# Exits 1 when something fails. A warning does not.
# shellcheck source=.agents/skills/guidelines/setup.sh
. "$(dirname "$0")/../guidelines/setup.sh"
setup_need jq
command=$1
url=${2%/}
[ -n "$url" ] || { echo "usage: audit.sh pages|links|headers <url> ..." >&2; exit 2; }
status=0

case $command in
pages)
  [ $# -ge 3 ] || { echo "usage: audit.sh pages <url> <build folder> [skip...]" >&2; exit 2; }
  build=$3
  shift 3
  [ -d "$build" ] || { echo "No build in $build: build the site first." >&2; exit 2; }
  wait=${PA11Y_WAIT:-1000}
  case $wait in '' | *[!0-9]*) echo "PA11Y_WAIT is not a number of milliseconds: $wait" >&2; exit 2 ;; esac
  out=$(mktemp -d)
  chrome=${PUPPETEER_EXECUTABLE_PATH:-}
  [ -n "$chrome" ] || [ ! -x "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ] ||
    chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  [ -n "$chrome" ] || chrome=$(command -v google-chrome chromium chromium-browser | head -n 1)
  export PUPPETEER_EXECUTABLE_PATH="$chrome" CHROME_PATH="$chrome"
  list=$out/pages
  (cd "$build" && find . -name '*.html' | sed 's|^\./||' | sort) >"$list"
  for skip in "$@"; do
    SKIP=$skip awk 'index($0, ENVIRON["SKIP"]) != 1' "$list" >"$list.new"
    mv "$list.new" "$list"
  done
  printf '%-40s %-8s %5s %5s %5s %5s\n' page device perf a11y bp seo
  while IFS= read -r page; do
    grep -qiE 'http-equiv=["'"'"']?refresh' "$build/$page" && continue
    seo=true
    if [ "$page" = 404.html ] ||
      grep -oiE '<meta[^>]*>' "$build/$page" | grep -i robots | grep -qi noindex; then
      seo=false
    fi
    path=/$(printf '%s' "$page" | sed -E 's|(^\|/)index\.html$|\1|')
    for device in mobile desktop; do
      preset=
      [ "$device" = desktop ] && preset=--preset=desktop
      report=$out/$(printf '%s' "$page" | sed 's|/|_|g; s|\.html$||')-$device.json
      npx -y lighthouse@12 "$url$path" --quiet --chrome-flags="--headless=new" $preset \
        --output=json --output-path="$report" >/dev/null 2>&1 </dev/null
      line=$(jq -r '.categories | [.performance, .accessibility, ."best-practices", .seo]
        | if any(. == null) then empty else map((.score // 0) * 100 | round) | @tsv end' "$report" 2>/dev/null)
      if [ "$(printf '%s' "$line" | wc -w)" -ne 4 ]; then
        echo "$path: Lighthouse could not run ($device)"
        status=1
        continue
      fi
      # shellcheck disable=SC2086
      set -- $line
      printf '%-40s %-8s %5s %5s %5s %5s\n' "$path" "$device" "$1" "$2" "$3" "$4"
      [ "$seo" = true ] || [ "$4" -ge 100 ] || echo "    SEO not counted: a 404 or noindex page"
      if [ "$1" -lt 90 ] || [ "$2" -lt 100 ] || [ "$3" -lt 90 ] || { [ "$seo" = true ] && [ "$4" -lt 100 ]; }; then
        echo "    warning: below the aim (90 performance and best practices, 100 accessibility and SEO):"
        jq -r --argjson seo "$seo" '. as $report | .categories | to_entries[]
          | select($seo or .key != "seo") | .value.auditRefs[].id as $id | $report.audits[$id] // empty
          | select(.score != null and .score < 0.9 and .scoreDisplayMode != "informative")
          | "    \(.id): \(.title)"' "$report" | sort -u
      fi
    done
    if ! npx -y pa11y@9 --runner axe --runner htmlcs --wait "$wait" --reporter json \
      "$url$path" >"$out/pa11y.json" 2>"$out/pa11y.log" </dev/null &&
      ! jq -e 'type == "array"' "$out/pa11y.json" >/dev/null 2>&1; then
      echo "$path: pa11y could not run: $(tail -n 1 "$out/pa11y.log")"
      status=1
      continue
    fi
    found=$(jq -r '.[] | select(.runnerExtras.needsFurtherReview | not)
      | "    \(.runner) \(.code) \(.selector)"' "$out/pa11y.json")
    if [ -n "$found" ]; then
      echo "$path: accessibility"
      echo "$found"
      status=1
    fi
  done <"$list"
  echo "Lighthouse reports: $out"
  ;;
links)
  npx -y linkinator@6 "$url/" --recurse --skip "^(?!${url})" || status=1
  npx -y linkinator@6 "$url/" --recurse || status=1
  ;;
headers)
  case $url in https://*) ;; *) echo "headers needs the live https:// url, not: $url" >&2; exit 2 ;; esac
  headers=$(curl -sIL "$url/" | tr -d '\r' | awk '/^HTTP\//{block=""} {block=block $0 "\n"} END{printf "%s", block}')
  for header in strict-transport-security 'x-content-type-options: *nosniff' referrer-policy \
    permissions-policy x-frame-options 'content-security-policy:.*frame-ancestors'; do
    printf '%s\n' "$headers" | grep -qiE "^$header" ||
      { echo "missing: $header"; status=1; }
  done
  host=${url#https://}
  final=$(curl -sIL -o /dev/null -w '%{url_effective}' "http://$host/")
  [ "${final%/}" = "$url" ] || { echo "http://$host/ ends at $final, not $url"; status=1; }
  ;;
*)
  echo "usage: audit.sh pages|links|headers <url> ..." >&2
  exit 2
  ;;
esac
exit "$status"
