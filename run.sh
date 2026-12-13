#!/bin/bash
# Nantiro 150M on a Mac with Apple silicon (M1 or newer, macOS 13+).
#
#   bash run.sh setup           download the launcher and the model (~140 MB, from Hugging Face; checks SHA-256)
#   bash run.sh chat            full-screen NANTIRO chat app (/help, /exit)
#   bash run.sh ask "question"  one answer
#   bash run.sh speed           speed + exactness test on this Mac (about 1 minute)
#
# Windows (Intel CPU): see "Run it on Windows" in README.md.
set -e
here="$(cd -- "$(dirname -- "$0")" && pwd)"
cd "$here"
REPO=Nantiro/Nantiro-150M-5.6B

fetch() {   # file : resumable download from Hugging Face into the same path
  mkdir -p "$(dirname "$1")"
  [ -s "$1" ] && return 0
  for i in $(seq 1 60); do
    curl -L --fail -C - --connect-timeout 20 --speed-limit 20000 --speed-time 60 -o "$1.part" \
      "https://huggingface.co/$REPO/resolve/main/$1" && { mv "$1.part" "$1"; return 0; }
    echo "retry $i"; sleep 3
  done
  return 1
}

case "${1:-}" in
  setup)
    for f in mac/nantiro mac/drafts.bin model/weights.npz model/tokenizer.json model/manifest.json; do fetch "$f"; done
    shasum -a 256 -c <<EOF
1bf096f05fbba2e95992016f5e43ac442ef3895ff4eedadf5bdecbd4606dcb17  mac/nantiro
b878a6389cd75870d1d18b6d058fd65d65c3ad9e9195d559e41aa38dd2d5c20d  mac/drafts.bin
642a85202d303e4ea1e9418c5702d899109ef3c3340be501f97136d9f992be63  model/weights.npz
54afa7a64b61095552f257f30607a2b238cce698f78dc19942ea93b46dd1f379  model/tokenizer.json
be0e25b073a7d5db676719cc7d905599c1549e5357acf6ac6dc50215fe55a451  model/manifest.json
EOF
    chmod +x mac/nantiro; xattr -d com.apple.quarantine mac/nantiro 2>/dev/null || true
    echo "ready: bash run.sh chat   or   bash run.sh speed"
    ;;
  chat)
    shift; exec bash mac/chat.sh "$@"
    ;;
  ask)
    shift; exec bash mac/chat.sh --prompt "$*"
    ;;
  speed)
    shift; exec bash mac/speed.sh "$@"
    ;;
  *)
    sed -n '2,9p' "$0"; exit 1
    ;;
esac
