# claude-link

A one-shot `/link` slash command for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) that bridges your current desktop session to your phone over **Tailscale** + **tmux** + **Termius**.

When you type `/link` inside Claude Code, it:

1. Detects your current Claude Code session id.
2. Creates a detached tmux session on your Mac named `link-<session-id>`.
3. Pre-stages `claude --resume <session-id>` inside that tmux session (typed at the prompt, **not** executed — to avoid fighting the live session for its lock).
4. Prints a Termius-ready host config to the chat: hostname, port, username, and a startup snippet that auto-attaches to the tmux session.

You `/exit` on desktop, tap the host in Termius on your phone, land inside tmux with the resume command prefilled, hit Enter, and you're back in the exact same conversation.

## Why

The Claude Code process is bolted to its terminal's pty — you can't cleanly transplant a *running* session into tmux mid-conversation (`reptyr` is unreliable on macOS due to SIP). But Claude Code persists every session to disk, so `claude --resume <id>` from any other terminal picks it back up with full context. `claude-link` automates the staging.

## Prereqs

**Mac (desktop side):**

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code) installed
- `tmux` — `brew install tmux`
- `jq` — `brew install jq`
- [Tailscale](https://tailscale.com/download) installed, running, and signed in
- Remote Login enabled: System Settings → General → Sharing → Remote Login

**Phone (mobile side):**

- [Termius](https://termius.com/) installed
- Tailscale installed, signed in, and connected (same tailnet as your Mac)

## Install

One-liner:

```bash
curl -fsSL https://raw.githubusercontent.com/BrodyKretz/claude-link/main/install.sh | bash
```

Or clone and run:

```bash
git clone https://github.com/BrodyKretz/claude-link.git
cd claude-link
./install.sh
```

The installer drops `commands/link.md` into `~/.claude/commands/link.md`. Slash commands in that directory are auto-discovered by Claude Code — no restart required.

## Usage

In any Claude Code session:

```
/link
```

The command outputs something like:

```
tmux session "link-ad0edd42-..." is ready.
"claude --resume ad0edd42-..." is pre-staged in it.

────────────────────────────────────────
  Termius — New Host
────────────────────────────────────────
  Label:            Claude — myproject
  IP or Hostname:   your-mac.tailXXXX.ts.net
                    (fallback: 100.x.y.z if MagicDNS is off)
  Use SSH:          on
  Use Mosh:         off
  Port:             22
  Username:         you
  Startup Snippet:  tmux attach -t link-ad0edd42-...
  Credentials:      your existing SSH key or password
────────────────────────────────────────
```

Open Termius on your phone, add a new host using those values, save, tap to connect. You'll land inside tmux with `claude --resume ...` already on the prompt. Press Enter to resume.

### Override session id

If auto-detection picks the wrong session (rare; happens only if two Claude Code processes wrote to their JSONL within the same second), pass the id explicitly:

```
/link <session-id>
```

## How it works under the hood

`commands/link.md` is a regular Claude Code [slash command](https://docs.anthropic.com/en/docs/claude-code/slash-commands). Its body contains a bash script that Claude executes via its Bash tool. The script:

- Resolves the session id from `$ARGUMENTS` or by picking the newest `.jsonl` in `~/.claude/projects/<encoded-cwd>/`.
- Reads your Tailscale DNS name and IPv4 from `tailscale status --self --json` and `tailscale ip -4`.
- Idempotently kills and recreates `tmux new -d -s link-<sid> -c <cwd>`, then `tmux send-keys` the resume command **without** pressing Enter.
- Prints a Termius-formatted host config.

Nothing is hardcoded to a specific user, hostname, or IP — it picks them up at runtime from your environment.

## Uninstall

```bash
rm ~/.claude/commands/link.md
```

## License

MIT
