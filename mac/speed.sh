#!/bin/bash
# Speed + exactness test for Nantiro 150M on this Mac (about 1 minute):   bash mac/speed.sh
# For best numbers: plug in the charger, close other apps and leave the Mac alone until it says DONE.
here="$(cd -- "$(dirname -- "$0")" && pwd)"
eng="$here/nantiro"; model="$here/../model"; prompts="$here/speed-prompts.json"

if [ "$(uname -s)" != "Darwin" ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != "1" ]; then
  echo "This launcher is for Macs with Apple silicon (M1 or newer)."
  echo "Launchers for NVIDIA RTX, NVIDIA Blackwell, Intel CPUs and AMD CPUs are in progress."
  exit 1
fi
chmod +x "$eng" 2>/dev/null
xattr -d com.apple.quarantine "$eng" 2>/dev/null

chip="$(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
ram=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1073741824 ))
pc="$(sysctl -n hw.perflevel0.physicalcpu 2>/dev/null)"; ec="$(sysctl -n hw.perflevel1.physicalcpu 2>/dev/null)"
power="$(pmset -g batt 2>/dev/null | head -1 | sed -e "s/.*'\(.*\)'.*/\1/")"
stamp="$(date +%Y%m%d-%H%M)"
out="$here/speed-result-$stamp-$(echo "$chip" | tr -c 'A-Za-z0-9\n' '-').txt"
tmp="$(mktemp -t nantiro-speed)"

median() { sort -n | awk '{ a[NR] = $1 } END { if (NR == 0) { print "?"; exit } if (NR % 2) printf "%.0f\n", a[(NR + 1) / 2]; else printf "%.0f\n", (a[NR / 2] + a[NR / 2 + 1]) / 2 }'; }
field() { awk -v pat="$1" -v key="$2" '$1 ~ pat && $0 ~ key { for (i = 1; i <= NF; i++) if ($i == key) print $(i + 1) }' "$tmp"; }
field2() { awk -v pat="$1" '$1 ~ pat && /first token/ { for (i = 1; i < NF; i++) if ($i == "token") print $(i + 1) }' "$tmp"; }

{
echo "Nantiro 150M - speed test with our launcher"
echo "Mac: ${chip:-?}, ${pc:-?} performance + ${ec:-?} efficiency cores, ${ram} GB, macOS $(sw_vers -productVersion), power: ${power:-?}"
echo

echo "1) Exactness: does this Mac write exactly the same answers as ours? (12 prompts x 128 tokens)"
if "$eng" --model "$model" --exact "$prompts" --trace-in "$here/speed-trace.txt" --draft-table "$here/drafts.bin" > "$tmp" 2>&1; then
  echo "   PASS: same tokens and same internal bits as on our Mac."
else
  echo "   DIFFERENT - please report this (the full output is below):"; cat "$tmp"
fi
echo

echo "2) Speed: tokens per second while writing (median of 5 runs per prompt)"
"$eng" --model "$model" --bench "$prompts" --runs 5 --draft-table "$here/drafts.bin" > "$tmp" 2>&1
SHORT=$(field '^(chat|code|math)-' decode | median); LONG=$(field '^long-' decode | median)
ALL=$(awk '/DECODE: median/ { printf "%.0f\n", $5 }' "$tmp"); PREF=$(field '^long-' prefill | median)
FTS=$(field2 '^(chat|code|math)-' | sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }')
FTL=$(field2 '^long-' | sort -n | awk '{ a[NR] = $1 } END { if (NR) print a[int((NR + 1) / 2)] }')
echo "   short questions (9 prompts):          ${SHORT:-?} tokens/s"
echo "   after reading a ~600-token document:  ${LONG:-?} tokens/s"
echo "   all 12 prompts:                       ${ALL:-?} tokens/s"
echo "   reading speed (prefill):              ${PREF:-?} tokens/s"
echo "   first token: ${FTS:-?} ms after a short question, ${FTL:-?} ms after the document"
echo
echo "   Ours (same test): Apple M2 1225 / 850 / 1124 tokens/s, Apple M4 1496 / 1028 / 1383 tokens/s."
echo
echo "DONE. Saved to: $out"
} 2>&1 | tee "$out"
rm -f "$tmp"
