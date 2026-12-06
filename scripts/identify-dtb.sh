#!/bin/bash
# Identify an R36S / clone from the stock card's DTB using the ArkOS4Clone database.
# Usage: scripts/identify-dtb.sh /Volumes/BOOT/rk3326-r35s-linux.dtb
set -euo pipefail
DTB="${1:?path to stock dtb}"
DB=$(mktemp)
curl -fsSL https://r36s.dpdns.org/dtbTools/data/arkos4clone.json -o "$DB"
MD5=$(md5 -q "$DTB" 2>/dev/null || md5sum "$DTB" | cut -d' ' -f1)
echo "md5: $MD5"
python3 -I - "$DB" "$MD5" <<'EOF'
import json, sys
db, md5 = sys.argv[1], sys.argv[2]
hits = []
def walk(o):
    if isinstance(o, dict):
        m = o.get("md5")
        if m == md5 or (isinstance(m, list) and md5 in m):
            hits.append(o.get("name"))
        for v in o.values(): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
walk(json.load(open(db)))
print("\n".join(hits) if hits else "No exact match: use https://r36s.dpdns.org/dtbTools.html for a panel-sequence match")
EOF
rm -f "$DB"
