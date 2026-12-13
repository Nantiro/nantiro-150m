#!/bin/bash
# Nantiro 150M chat on a Mac with Apple silicon (M1 or newer, macOS 13 or newer).
#   bash mac/chat.sh                                   full-screen chat app (/help for commands, /exit to quit)
#   bash mac/chat.sh --plain                           simple line-by-line chat (type /exit to quit)
#   bash mac/chat.sh --prompt "Why is the sky blue?"   one answer, plain text
# The chat app needs Python 3.9 or newer, which comes with Apple's Command Line Tools (xcode-select --install);
# without it the simple chat starts instead. Options: --max-tokens N, --threads N, --drafts 0 (no guess table),
# and for the app --no-intro. Each question starts fresh (no conversation history yet).
here="$(cd -- "$(dirname -- "$0")" && pwd)"
eng="$here/nantiro"

if [ "$(uname -s)" != "Darwin" ] || [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != "1" ]; then
  echo "This launcher is for Macs with Apple silicon (M1 or newer)."
  echo "Launchers for NVIDIA RTX, NVIDIA Blackwell, Intel CPUs and AMD CPUs are in progress."
  exit 1
fi
major="$(sw_vers -productVersion 2>/dev/null | cut -d. -f1)"
if [ -n "$major" ] && [ "$major" -lt 13 ] 2>/dev/null; then
  echo "This launcher needs macOS 13 or newer (this Mac has $(sw_vers -productVersion))."
  exit 1
fi

# Downloads lose the "executable" flag, and files saved by a web browser are quarantined: fix both for the engine.
chmod +x "$eng" 2>/dev/null
xattr -d com.apple.quarantine "$eng" 2>/dev/null

plain() {   # the engine's own simple chat (also used for --prompt and when input or output is not a terminal)
  local args=() a
  for a in "$@"; do [ "$a" != "--plain" ] && [ "$a" != "--no-intro" ] && args+=("$a"); done
  exec "$eng" --model "$here/../model" --draft-table "$here/drafts.bin" --max-tokens 512 ${args[@]+"${args[@]}"}
}

for a in "$@"; do
  if [ "$a" = "--plain" ] || [ "$a" = "--prompt" ]; then plain "$@"; fi
done
if [ ! -t 0 ] || [ ! -t 1 ]; then plain "$@"; fi

py="$(command -v python3 2>/dev/null)"
# Apple's /usr/bin/python3 is only a placeholder until the Command Line Tools are installed: do not trigger its pop-up.
if [ "$py" = "/usr/bin/python3" ] && ! xcode-select -p >/dev/null 2>&1; then py=""; fi
if [ -n "$py" ] && "$py" -c 'import sys; sys.exit(sys.version_info < (3, 9))' >/dev/null 2>&1; then
  exec "$py" "$here/app/nantiro_app.py" "$@"
fi
echo "Python 3.9 or newer was not found, so the simple chat starts. For the full-screen app: xcode-select --install"
plain "$@"
