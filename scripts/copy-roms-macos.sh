#!/bin/bash
# Copy a ROM folder tree (e.g. a backup of the stock card's EASYROMS) onto a
# freshly first-booted (d)ArkOS4Clone card, only into folders EmulationStation knows.
# Usage: scripts/copy-roms-macos.sh <source-roms-dir> [es_systems.cfg]
#   es_systems.cfg: from the firmware (rootfs/dArkOS/etc/emulationstation/ in the arkos4clone repo)
# Run AFTER first boot: first boot re-creates EASYROMS.
set -euo pipefail
SRC="${1:?source roms dir}"
ES_CFG="${2:-es_systems.cfg}"
DEST=/Volumes/EASYROMS
[ -d "$DEST/gba" ] || { echo "EASYROMS not mounted or not initialised by first boot"; exit 1; }

RS=(rsync -rt --modify-window=2 --exclude '._*' --exclude '.DS_Store' --exclude 'Thumbs.db')

for d in $(grep -o '<path>/roms/[^<]*</path>' "$ES_CFG" | sed -E 's#<path>/roms/##; s#</path>##; s#/.*##' | sort -u) bios savestates; do
  [ -d "$SRC/$d" ] || continue
  n=$(find "$SRC/$d" -type f ! -name '._*' ! -name '.DS_Store' | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] || continue
  # never overwrite files the firmware already placed (e.g. psp/ppsspp configs)
  echo "  $d ($n files)"
  mkdir -p "$DEST/$d"
  "${RS[@]}" --ignore-existing "$SRC/$d/" "$DEST/$d/"
done

find "$DEST" -name '._*' -delete 2>/dev/null || true
rm -rf "$DEST/.fseventsd" 2>/dev/null || true
df -h "$DEST"
