#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROMDIR="$HOME/RetroPie/roms/arcade"
PLATFORM="mame"
SCRAPER="screenscraper"   # arcadedb for metadata; screenscraper for art
LIST="$HOME/favorites_mame.txt"
REPLACE_SCREENSHOTS=0

if [[ "${1:-}" == "--replace-screenshots" ]]; then
  REPLACE_SCREENSHOTS=1
  shift
fi

# Force where gamelist/media get generated (so we know where to look)
OUTDIR="$HOME/RetroPie/roms/arcade"
MARQ_DIR="$OUTDIR/media/marquees"

SCRAPE_FLAGS=(
  --flags videos
  --flags noresize
  --flags onlymissing
)

GEN_FLAGS=(
  --flags videos
  --flags skipexistingscreenshots
  --flags skipexistingmarquees
  --flags skipexistingvideos
)

mkdir -p "$(dirname "$LIST")"

if (( $# == 0 )); then
  echo "Usage: $(basename "$0") [--replace-screenshots] <rom.zip> [more.zip ...]"
  exit 2
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf -- "$WORK_DIR"' EXIT
RUN_LIST="$WORK_DIR/roms.txt"
printf '%s\n' "$@" > "$RUN_LIST"

# Add ROMs to persistent include list
for rom in "$@"; do
  [[ -e "$ROMDIR/$rom" ]] || { echo "ERROR: ROM not found: $ROMDIR/$rom"; exit 3; }
done

# Add ROMs to persistent include list
for rom in "$@"; do
  echo "$rom" >> "$LIST"
done

# Deduplicate
sort -u "$LIST" -o "$LIST"

if (( REPLACE_SCREENSHOTS )); then
  echo "==> Replacing requested screenshots with raw cached screenshots"
  Skyscraper -p "$PLATFORM" -s cache -i "$ROMDIR" \
    -g "$WORK_DIR/gamelist" -o "$WORK_DIR/media" \
    -a "$SCRIPT_DIR/romscrape-screenshot-artwork.xml" \
    --includefrom "$RUN_LIST"

  mkdir -p "$OUTDIR/media/screenshots"
  for rom in "$@"; do
    filename="${rom##*/}"
    filename="${filename%.*}"
    screenshot="$WORK_DIR/media/screenshots/$filename.png"
    [[ -f "$screenshot" ]] || {
      echo "ERROR: Skyscraper did not generate a screenshot for $rom" >&2
      exit 4
    }
    cp -f -- "$screenshot" "$OUTDIR/media/screenshots/$filename.png"
  done
  exit 0
fi

echo "==> Scraping missing assets (no resize)"
Skyscraper -p "$PLATFORM" -s "$SCRAPER" -i "$ROMDIR" \
  "${SCRAPE_FLAGS[@]}" \
  --includefrom "$LIST"

echo "==> Generating gamelist/media into: $OUTDIR"
Skyscraper -p "$PLATFORM" -s cache -i "$ROMDIR" -g "$OUTDIR" \
  -a "$SCRIPT_DIR/romscrape-screenshot-artwork.xml" \
  "${GEN_FLAGS[@]}" \
  --includefrom "$LIST"

# Archive the generated gamelist with a timestamp
if [[ -f "$OUTDIR/gamelist.xml" ]]; then
  TIMESTAMP=$(date +%Y%m%d_%H%M%S)
  mv "$OUTDIR/gamelist.xml" "$OUTDIR/gamelist_$TIMESTAMP.xml"
  echo "==> Archived gamelist to: gamelist_$TIMESTAMP.xml"
fi

# echo
# echo "==> Marquee resolutions in: $MARQ_DIR"
# if [[ ! -d "$MARQ_DIR" ]]; then
#   echo "  (no marquee output directory found)"
#   exit 0
# fi
#
# find "$MARQ_DIR" -type f -iname '*.png' -print0 \
# | xargs -0 -r file \
# | sed -nE 's/^(.*): .* ([0-9]+) x ([0-9]+).*/  \1  ->  \2x\3/p'

