# Super-Aware — Claude Code hooks

Two tiny PowerShell hook scripts + a one-line setup prompt that give
Claude Code the ability to talk to
[Super-Aware](https://twochi.com/tools/super-aware) — a frameless
Windows widget that surfaces every Claude Code session waiting for your
attention across all your monitors.

## Why you need this

Super-Aware reads from `~/.claude/notifications.log`, an NDJSON file
that *doesn't exist* on a fresh Claude Code install. This repo gives
Claude Code the hooks that create and append to it. After a one-time
setup you get:

- A sound + spoken notification when Claude finishes a task
- A row in Super-Aware pinpointing the exact monitor holding the
  waiting window
- Model + effort chips on each row
- A row that disappears the moment you type your next prompt

## The easiest way to install — paste this into Claude Code

Open any Claude Code session (on the machine where you want
Super-Aware to work) and send this single prompt:

> Please follow the setup instructions at
> <https://github.com/twochillc/SuperAware-Setup/blob/main/INSTALL.md>
> — install the Super-Aware hooks on this machine.

Claude Code will fetch the file, write the two PowerShell scripts into
`~/.claude/sounds/`, patch `~/.claude/settings.json` with the hook
entries, and verify the install. Takes about 30 seconds.

## The manual way

If you'd rather do it yourself:

1. Copy `scripts/play-notification.ps1`, `scripts/record-prompt-time.ps1`,
   and `scripts/notification.mp3` into `~/.claude/sounds/` (create the
   directory if needed).
2. Open `~/.claude/settings.json` and merge in the hook entries from
   the `Settings patch` section of [`INSTALL.md`](INSTALL.md).
3. Restart any running Claude Code sessions so they re-read settings.

## What the hooks do

- **`play-notification.ps1`** runs on Claude Code's `Stop` event (every
  time Claude finishes working). It writes a `notification` line to
  `~/.claude/notifications.log`, plays `notification.mp3` briefly, and
  speaks the conversation name. It also captures the model
  (e.g. `claude-opus-4-7`) and the global `effortLevel` so the widget
  can show chips.
- **`record-prompt-time.ps1`** runs on `UserPromptSubmit` (every time
  you send a prompt). It writes a `resume` line to the same log so
  Super-Aware can clear the row. Built-in slash commands that don't
  reach the model (`/rename`, etc.) are skipped so a rename doesn't
  erase your pending callback row.

Both hooks are safe: they only append to the log and a small per-session
timestamp file. Nothing leaves your machine.

## Uninstall

```powershell
Remove-Item "$env:USERPROFILE\.claude\sounds\play-notification.ps1" -ErrorAction SilentlyContinue
Remove-Item "$env:USERPROFILE\.claude\sounds\record-prompt-time.ps1" -ErrorAction SilentlyContinue
Remove-Item "$env:USERPROFILE\.claude\sounds\notification.mp3" -ErrorAction SilentlyContinue
```

Then open `~/.claude/settings.json` and remove the two hook entries you
added during install. Optionally delete `~/.claude/notifications.log`
and `~/.claude/sounds/timestamps/` to reclaim disk space.

## License

MIT — see [LICENSE](LICENSE).

## Related

- Download **Super-Aware**: <https://twochi.com/tools/super-aware>
- Super-Aware source: <https://github.com/amosvizer/super-aware>
- Signed release channel: <https://github.com/twochillc/SuperAware-Releases>
