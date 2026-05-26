#!/usr/bin/env bash
# claude-link installer
#
# Drops the /link slash command into ~/.claude/commands/ so it's
# available in every Claude Code session.
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/<you>/claude-link/main/install.sh | bash
# or, from a local clone:
#   ./install.sh

set -eo pipefail

REPO_RAW="${CLAUDE_LINK_REPO_RAW:-https://raw.githubusercontent.com/BrodyKretz/claude-link/main}"
DEST_DIR="$HOME/.claude/commands"
DEST_FILE="$DEST_DIR/link.md"

mkdir -p "$DEST_DIR"

# If running from a local clone, prefer the local file.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
LOCAL_SRC="$SCRIPT_DIR/commands/link.md"

if [ -f "$LOCAL_SRC" ]; then
  cp "$LOCAL_SRC" "$DEST_FILE"
  echo "Installed /link from local clone -> $DEST_FILE"
else
  curl -fsSL "$REPO_RAW/commands/link.md" -o "$DEST_FILE"
  echo "Installed /link from $REPO_RAW -> $DEST_FILE"
fi

# Optional prereq check (warn only — don't fail install)
echo ""
echo "Checking prereqs..."
for tool in tmux tailscale jq; do
  if command -v "$tool" >/dev/null 2>&1; then
    echo "  ok    $tool"
  else
    echo "  miss  $tool   (install before using /link)"
  fi
done

if command -v tailscale >/dev/null 2>&1; then
  if tailscale status >/dev/null 2>&1; then
    echo "  ok    tailscale is running"
  else
    echo "  warn  tailscale is installed but not running/logged in"
  fi
fi

echo ""
echo "Done. Open a new Claude Code session and type /link to try it."
