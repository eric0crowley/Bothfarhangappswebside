#!/usr/bin/env bash
# Build the Cloudflare Pages site (static web version) for Bothfarhangappswebside.
#
# Both Android apps are WebView shells over their app/src/main/assets/www/
# folders, so the web version is simply those folders mounted at /lex/ and
# /gram/ behind a launcher page. Nothing in the Android sources is modified;
# everything lands in dist/ (gitignored).
#
# Source resolution:
#   1. If lex/app/src/main/assets/www and gram/app/src/main/assets/www exist in
#      THIS repo, they are used as-is (no network access needed).
#   2. Otherwise the exact snapshot is fetched from the public repository
#      https://github.com/eric0crowley/FarhangLex-and-FarhangGram-.git
#      (shallow clone + sparse-checkout, pinned to SRC_SHA below).
#      The fetched HEAD is verified against the pinned SHA; on any mismatch or
#      fetch failure the build stops with a clear error instead of producing an
#      empty or partial dist/.
#
# The temporary source checkout lives in .cache/farhang-src/ (gitignored) and
# is never committed.
#
# Overridable via environment variables:
#   FARHANG_SRC_REPO, FARHANG_SRC_BRANCH, FARHANG_SRC_SHA, FARHANG_SRC_DIR,
#   FARHANG_EXPECTED_FILES, FARHANG_MAX_FILE_BYTES
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
cd "$ROOT"

SRC_REPO="${FARHANG_SRC_REPO:-https://github.com/eric0crowley/FarhangLex-and-FarhangGram-.git}"
SRC_BRANCH="${FARHANG_SRC_BRANCH:-arena/f576edfe-farhanglex-and-farhanggram}"
SRC_SHA="${FARHANG_SRC_SHA:-ea1af766dfb88b5ea8006ceff8330cb2ed5022ae}"
SRC_DIR="${FARHANG_SRC_DIR:-.cache/farhang-src}"

# Known-good baseline for the pinned snapshot above (Cloudflare Pages free plan
# allows 20,000 files per deployment and 25 MiB per file).
EXPECTED_FILES="${FARHANG_EXPECTED_FILES:-15820}"
MAX_FILE_BYTES="${FARHANG_MAX_FILE_BYTES:-26214400}"

LEX_WWW="lex/app/src/main/assets/www"
GRAM_WWW="gram/app/src/main/assets/www"
LEX_ICON="lex/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"
GRAM_ICON="gram/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"

die() {
  echo "ERROR: $*" >&2
  exit 1
}

require_file() {
  [ -f "$1" ] || die "missing required file: $1"
}

fetch_sources() {
  local cache="$ROOT/$SRC_DIR"

  command -v git >/dev/null 2>&1 || die "git is required to fetch the Android sources"

  echo "==> Local Android sources not found; fetching the pinned snapshot"
  echo "    repo:   $SRC_REPO"
  echo "    branch: $SRC_BRANCH"
  echo "    commit: $SRC_SHA"
  echo "    into:   $SRC_DIR (gitignored, not committed)"

  rm -rf "$cache"
  mkdir -p "$cache"
  git -C "$cache" init -q
  git -C "$cache" remote add origin "$SRC_REPO"
  git -C "$cache" sparse-checkout init --cone
  git -C "$cache" sparse-checkout set \
    "$LEX_WWW" \
    "$GRAM_WWW" \
    "$(dirname "$LEX_ICON")" \
    "$(dirname "$GRAM_ICON")"

  # Try to fetch the pinned commit directly; fall back to the branch tip (the
  # SHA is verified afterwards either way). The blob filter keeps the download
  # to the sparse paths only; if the server rejects it, retry without a filter.
  local fetched=0
  if git -C "$cache" fetch --depth 1 --filter=blob:none origin "$SRC_SHA" >/dev/null 2>&1; then
    fetched=1
  elif git -C "$cache" fetch --depth 1 origin "$SRC_SHA" >/dev/null 2>&1; then
    fetched=1
  fi

  if [ "$fetched" -ne 1 ]; then
    echo "    (commit fetch failed; trying branch tip $SRC_BRANCH)" >&2
    if git -C "$cache" fetch --depth 1 --filter=blob:none origin "$SRC_BRANCH" >/dev/null 2>&1; then
      fetched=1
    elif git -C "$cache" fetch --depth 1 origin "$SRC_BRANCH" >/dev/null 2>&1; then
      fetched=1
    fi
  fi

  [ "$fetched" -eq 1 ] || die "could not fetch the Android sources from $SRC_REPO (network or repo access problem)"

  if ! git -C "$cache" checkout --detach "$SRC_SHA" >/dev/null 2>&1; then
    die "pinned commit $SRC_SHA is not available (branch $SRC_BRANCH may have moved and dropped the commit)"
  fi

  local head
  head="$(git -C "$cache" rev-parse HEAD)"
  [ "$head" = "$SRC_SHA" ] || die "checked out HEAD $head does not match the pinned commit $SRC_SHA"

  echo "    verified: HEAD == $SRC_SHA"
}

# ---------------------------------------------------------------- source root
SRC_MODE="local"
SRC_ROOT="."
if [ -f "$LEX_WWW/index.html" ] && [ -f "$GRAM_WWW/index.html" ]; then
  echo "==> Using the Android sources in this repository (lex/ and gram/)"
else
  SRC_MODE="fetched"
  fetch_sources
  SRC_ROOT="$SRC_DIR"
fi

# ------------------------------------------------------------ required inputs
for p in \
  "$SRC_ROOT/$LEX_WWW/index.html" \
  "$SRC_ROOT/$GRAM_WWW/index.html" \
  "$SRC_ROOT/$LEX_ICON" \
  "$SRC_ROOT/$GRAM_ICON" \
  "web-src/index.html" \
  "web-src/manifest.webmanifest" \
  "web-src/_headers" \
  "web-src/_redirects"
do
  require_file "$p"
done

# --------------------------------------------------------------------- build
rm -rf dist
mkdir -p dist/lex dist/gram dist/icons

# Launcher (homepage with the two app icons)
cp web-src/index.html dist/index.html
cp web-src/manifest.webmanifest dist/manifest.webmanifest
cp web-src/_headers dist/_headers
cp web-src/_redirects dist/_redirects

# The two apps, as-is (relative paths inside each www/ keep working under /lex/ and /gram/)
cp -R "$SRC_ROOT/$LEX_WWW/." dist/lex/
cp -R "$SRC_ROOT/$GRAM_WWW/." dist/gram/
rm -f dist/lex/test-cards.html

# App icons for the launcher page
cp "$SRC_ROOT/$LEX_ICON" dist/icons/farhanglex.png
cp "$SRC_ROOT/$GRAM_ICON" dist/icons/farhanggram.png
cp dist/icons/farhanglex.png dist/favicon.png

# ------------------------------------------------------------------- checks
for p in \
  dist/index.html \
  dist/lex/index.html \
  dist/gram/index.html \
  dist/icons/farhanglex.png \
  dist/icons/farhanggram.png \
  dist/favicon.png \
  dist/manifest.webmanifest
do
  [ -f "$p" ] || die "build output is incomplete: $p was not produced"
done

COUNT="$(find dist -type f | wc -l | tr -d ' ')"
MAX_BYTES="$(find dist -type f -printf '%s\n' | awk 'BEGIN{m=0} {if ($1>m) m=$1} END{print m}')"

echo "Built dist/ : $COUNT files, largest file: $MAX_BYTES bytes"
du -sh dist || true

[ "$COUNT" -gt 0 ] || die "dist/ is empty — refusing to publish an empty site"

# The pinned snapshot is deterministic, so a different file count means the
# fetch was incomplete (or the baseline changed on purpose).
if [ "$SRC_MODE" = "fetched" ] && [ "$COUNT" -ne "$EXPECTED_FILES" ]; then
  if [ "$COUNT" -lt "$EXPECTED_FILES" ]; then
    die "dist/ has $COUNT files but $EXPECTED_FILES were expected — the fetched source looks incomplete"
  fi
  die "dist/ has $COUNT files but $EXPECTED_FILES were expected — update FARHANG_EXPECTED_FILES if this change is intentional"
fi

if [ "$COUNT" -gt 20000 ]; then
  die "more than 20,000 files — Cloudflare Pages free-plan limit exceeded"
fi

if [ "$SRC_MODE" = "fetched" ] && [ "$MAX_BYTES" -ne 3321424 ]; then
  echo "WARNING: largest file is $MAX_BYTES bytes (baseline was 3321424); check the source snapshot" >&2
fi

if [ "$MAX_BYTES" -gt "$MAX_FILE_BYTES" ]; then
  die "a file exceeds the 25 MiB Cloudflare Pages limit ($MAX_BYTES bytes)"
fi

echo "OK: dist/ is ready for Cloudflare Pages (source: $SRC_MODE)"
