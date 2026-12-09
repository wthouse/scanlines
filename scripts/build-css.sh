#!/usr/bin/env bash
#
# Compiles assets/scss/ into assets/css/scanlines.css, the stylesheet the theme
# actually serves.
#
# Why the CSS is committed rather than compiled during each site's build: the
# SCSS reads no site configuration (everything a user can set reaches the page
# as CSS custom properties in baseof.html), so every site compiled exactly the
# same bytes. Compiling at site-build time bought nothing and cost every user a
# Dart Sass install — Hugo shells out to a separate `sass` binary and fails the
# build without one ("TOCSS-DART: ... Dart Sass not found"). Shipping the
# output keeps the theme working on any Hugo >= 0.146 with nothing else
# installed, which matters more now that Hugo no longer ships an "extended"
# edition (0.170+).
#
# Run this after any change under assets/scss/ and commit both. CI runs it with
# --check and fails if the committed CSS is out of date.
#
#   bash scripts/build-css.sh           # rebuild assets/css/scanlines.css
#   bash scripts/build-css.sh --check   # exit 1 if it would change
#
# Needs Node (for npx). The Sass version is pinned so the output is byte-for-byte
# reproducible between your machine and CI; bump it deliberately.

set -euo pipefail

SASS_VERSION="1.109.0"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/assets/scss/main.scss"
OUT="$ROOT/assets/css/scanlines.css"

tmp="$(mktemp)"
trap 'rm -f "$tmp" "$tmp.body"' EXIT

npx --yes "sass@${SASS_VERSION}" --no-source-map --no-charset --style=expanded "$SRC" "$tmp.body"
{
  # @charset must be the first bytes of the file to count, so it goes ahead of
  # the banner. The CSS has non-ASCII content (box-drawing glyphs in content:).
  echo '@charset "UTF-8";'
  echo "/* Scanlines theme stylesheet. GENERATED from assets/scss/ by"
  echo "   scripts/build-css.sh (Dart Sass ${SASS_VERSION}). Do not edit by hand —"
  echo "   change the SCSS and rerun the script. */"
  cat "$tmp.body"
} > "$tmp"

if [ "${1:-}" = "--check" ]; then
  if ! cmp -s "$tmp" "$OUT"; then
    echo "::error::assets/css/scanlines.css is out of date with assets/scss/ — run scripts/build-css.sh and commit the result" >&2
    diff -u "$OUT" "$tmp" | head -40 >&2 || true
    exit 1
  fi
  echo "assets/css/scanlines.css is up to date"
else
  mkdir -p "$(dirname "$OUT")"
  mv "$tmp" "$OUT"
  echo "wrote ${OUT#"$ROOT"/}"
fi
