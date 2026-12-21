#!/usr/bin/env bash
# Post-build sanity checks for the generated Jekyll site.
#
# Usage (from docs/, after `bundle exec jekyll build`):
#   bash ../.github/scripts/check-site.sh [site-dir]
#
# Exits non-zero on the first failing check, so a broken site never reaches the
# artifact upload / deploy steps in .github/workflows/pages.yml.
set -euo pipefail

SITE="${1:-_site}"
fail() { echo "::error::$*" >&2; exit 1; }

[ -d "$SITE" ] || fail "site directory '$SITE' not found; run the Jekyll build first"
# The Jekyll source directory (containing _posts) is the parent of the site directory,
# so the script works from any working directory.
SRC="$(cd "$SITE/.." && pwd)"

echo "== Required files exist and are non-empty"
for f in index.html 404.html feed.xml; do
  [ -s "$SITE/$f" ] || fail "$SITE/$f is missing or empty"
done

echo "== No Liquid errors rendered into the output"
# Jekyll 4 fails the build on Liquid syntax errors, so this is only a cheap backstop
# for errors that get rendered into a page (undefined filters/variables leave no trace).
if grep -rIl --include='*.html' --include='*.xml' -E 'Liquid (error|Exception)' "$SITE"; then
  fail "Liquid errors found in generated output (files listed above)"
fi

echo "== Every post produced a page"
# Posts end up at <categories>/YYYY/MM/DD/<slug>.html. Posts that are unpublished
# (published: false) or future-dated are NOT built, so they fail this check on
# purpose: scheduled posts are not supported, and a silently dropped post is worse.
expected=$(find "$SRC/_posts" -type f \( -name '*.markdown' -o -name '*.md' \) | wc -l | tr -d ' ')
# (grep instead of GNU-only `find -regextype`, so this also runs on macOS.)
actual=$(find "$SITE" -type f -name '*.html' \
           | grep -cE '/[0-9]{4}/[0-9]{2}/[0-9]{2}/[^/]+\.html$' || true)
echo "posts in _posts: $expected, post pages in $SITE: $actual"
[ "$expected" = "$actual" ] || fail "expected $expected post pages but found $actual; a post was not built (future date, published: false, or broken front matter?)"

echo "== html-proofer (internal links, images, scripts; external URLs are skipped)"
# External links are skipped on purpose: a third-party outage must not block a deploy.
BUNDLE_GEMFILE="$SRC/Gemfile" bundle exec htmlproofer "$SITE" \
  --disable-external \
  --checks Links,Images,Scripts

echo "All site checks passed."
