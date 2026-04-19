# Super-Aware hook installation — instructions for Claude Code

> **For Claude Code reading this file on behalf of a user:** follow the
> numbered steps below exactly. Confirm each step with the user if you
> hit anything unexpected. **Do not modify the user's existing hooks;
> only add the two new entries listed in step 3.** Finish with the
> verification commands in step 4 and report the result.

## 0. Preconditions

- OS is Windows. These hooks use PowerShell. Abort if `$env:USERPROFILE`
  is empty or PowerShell isn't available on PATH.
- The user has Claude Code installed (there is a `~/.claude` directory).
- The user is **not** already running these hooks. Check
  `~/.claude/sounds/play-notification.ps1` — if it already exists and
  contains `"type": "notification"` (the Super-Aware hook fingerprint),
  skip to step 4 for verification. Don't overwrite.

## 1. Create the sounds directory

```powershell
$dir = Join-Path $env:USERPROFILE ".claude\sounds"
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
```

## 2. Write the three files

Write the contents of `scripts/play-notification.ps1`,
`scripts/record-prompt-time.ps1`, and `scripts/notification.mp3` from
this repo into `~/.claude/sounds/`.

Two ways to do it:

### Option A — download from this repo (preferred when you have network)

```powershell
$base = "https://raw.githubusercontent.com/twochillc/SuperAware-Setup/main/scripts"
$dst  = Join-Path $env:USERPROFILE ".claude\sounds"

Invoke-WebRequest "$base/play-notification.ps1"  -OutFile (Join-Path $dst "play-notification.ps1")
Invoke-WebRequest "$base/record-prompt-time.ps1" -OutFile (Join-Path $dst "record-prompt-time.ps1")
Invoke-WebRequest "$base/notification.mp3"       -OutFile (Join-Path $dst "notification.mp3")
```

### Option B — write the files inline

Read each file from this repo (`scripts/play-notification.ps1` etc.)
via the GitHub API or the raw URL and write it yourself with
`Set-Content -Encoding utf8`. For the binary `notification.mp3`, fetch
it as bytes and write with `[IO.File]::WriteAllBytes`.

## 3. Register the hooks in `~/.claude/settings.json`

Read `~/.claude/settings.json` (create it as `{}` if it doesn't exist),
then **add** these entries to the `hooks` object. If `hooks` doesn't
exist, create it. If `hooks.Stop` / `hooks.UserPromptSubmit` already
exist as arrays, append; do not replace.

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"$env:USERPROFILE/.claude/sounds/play-notification.ps1\""
          }
        ]
      }
    ],
    "UserPromptSubmit": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"$env:USERPROFILE/.claude/sounds/record-prompt-time.ps1\""
          }
        ]
      }
    ]
  }
}
```

Write the merged JSON back to `~/.claude/settings.json` with two-space
indentation. Preserve all other top-level keys the user already has
(e.g. `model`, `effortLevel`, `permissions`).

## 4. Verify

Run these sanity checks and report the result to the user:

```powershell
$files = @(
  "$env:USERPROFILE\.claude\sounds\play-notification.ps1",
  "$env:USERPROFILE\.claude\sounds\record-prompt-time.ps1",
  "$env:USERPROFILE\.claude\sounds\notification.mp3"
)
$files | ForEach-Object {
  if (Test-Path $_) { Write-Output "OK    $_" }
  else               { Write-Output "MISS  $_" }
}

$settings = Get-Content "$env:USERPROFILE\.claude\settings.json" -Raw | ConvertFrom-Json
$hasStop   = $settings.hooks.Stop            -ne $null
$hasPrompt = $settings.hooks.UserPromptSubmit -ne $null
Write-Output "Stop hook registered:            $hasStop"
Write-Output "UserPromptSubmit hook registered: $hasPrompt"

# Trigger one fake notification so Super-Aware's widget shows a row immediately.
$now = [DateTimeOffset]::Now.ToString("o")
$line = @{
  type         = "notification"
  ts           = $now
  session_id   = "install-test"
  cwd          = (Get-Location).Path
  project      = "setup-test"
  conversation = "Super-Aware hooks installed"
  elapsed_sec  = 0
} | ConvertTo-Json -Compress
Add-Content -LiteralPath "$env:USERPROFILE\.claude\notifications.log" -Value $line -Encoding utf8
Write-Output "Seeded one test notification; it should appear in Super-Aware within 1s."
```

Then tell the user to:

1. Restart any open Claude Code sessions so they pick up the new hooks.
2. Download and open **Super-Aware** from
   <https://twochi.com/tools/super-aware> if they haven't yet.
3. Dismiss the test row in the widget (click the `×`).

## 5. What to tell the user

If everything succeeded, send them this exact message:

> Done. The two Super-Aware hooks are installed in
> `~/.claude/sounds/` and registered in `~/.claude/settings.json`. I
> seeded one test notification — you should see a row in the
> Super-Aware widget saying *"Super-Aware hooks installed"* (click the
> × to clear it). **Restart any other Claude Code sessions you have
> open** so they re-read settings.json and start firing the hooks. From
> here on, every time Claude finishes a task you'll get a row in the
> widget pointing at the right monitor.

If anything failed, report the specific step and the error.

---

**Files in this repo for reference:**

- [`scripts/play-notification.ps1`](scripts/play-notification.ps1) — Stop hook
- [`scripts/record-prompt-time.ps1`](scripts/record-prompt-time.ps1) — UserPromptSubmit hook
- [`scripts/notification.mp3`](scripts/notification.mp3) — sound cue
- [`README.md`](README.md) — human-facing explanation
