---
description: Bridge this Claude Code session to your iPhone via tmux + Tailscale + Termius
argument-hint: "[session-id]"
---

Run the bash script below in a single Bash tool call. Then print its stdout to the user verbatim with no extra commentary, summary, or preamble. If the script exits with an error, print the error message and stop.

```bash
set -eo pipefail

# 1. Resolve session id (positional arg overrides auto-detect)
sid="$ARGUMENTS"
if [ -z "$sid" ]; then
  enc=$(echo "$PWD" | sed 's/[^a-zA-Z0-9-]/-/g')
  newest=$(ls -t "$HOME/.claude/projects/$enc"/*.jsonl 2>/dev/null | head -1 || true)
  if [ -z "$newest" ]; then
    newest=$(ls -t "$HOME"/.claude/projects/*/*.jsonl 2>/dev/null | head -1 || true)
  fi
  if [ -z "$newest" ]; then
    echo "Error: couldn't auto-detect session id. Pass it explicitly: /link <session-id>"
    exit 1
  fi
  sid=$(basename "$newest" .jsonl)
fi

# 2. Prereq checks
command -v tmux >/dev/null 2>&1 || { echo "Error: tmux not installed. Run: brew install tmux"; exit 1; }
command -v tailscale >/dev/null 2>&1 || { echo "Error: tailscale not installed. Get it at https://tailscale.com/download"; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "Error: jq not installed. Run: brew install jq"; exit 1; }
tailscale status >/dev/null 2>&1 || { echo "Error: tailscale not running or not logged in. Open the Tailscale app."; exit 1; }

# 3. Gather connection info
dns=$(tailscale status --self --json | jq -r '.Self.DNSName' | sed 's/\.$//')
ip=$(tailscale ip -4 | head -1)
proj=$(basename "$PWD")

# 4. (Re)create the staged tmux session — fixed name "claude" so the
#    Termius Startup Snippet stays stable across /link invocations.
tmux kill-session -t claude 2>/dev/null || true
tmux new -d -s claude -c "$PWD"
tmux send-keys -t claude "claude --resume $sid"

# 5. Output (verbatim to user)
cat <<EOF
tmux session "claude" is ready (replaced any previous /link bridge).
"claude --resume $sid" is pre-staged in it (not executed yet — you press Enter on the phone).

Already set up the Termius host before? Just tap it — the Startup Snippet
runs automatically and drops you straight into the staged tmux session.
The fields below are only needed for the one-time host creation.

────────────────────────────────────────
  Termius — New Host  (one-time setup)
────────────────────────────────────────
  Label:            Claude — $proj
  IP or Hostname:   $dns
                    (fallback: $ip if MagicDNS is off)
  Use SSH:          on
  Use Mosh:         off
  Port:             22
  Username:         $USER
  Startup Snippet:  tmux attach -t claude
  Credentials:      your existing SSH key or password
────────────────────────────────────────

Flow:
  1. /exit this Claude session (so the conversation file lock is released).
  2. Open Termius on your phone, tap the host.
  3. You'll land inside tmux with "claude --resume $sid" prefilled.
  4. Press Enter to resume the conversation.
EOF
```
