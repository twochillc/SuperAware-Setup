try {
    $stdin = [Console]::In.ReadToEnd()
    $data = $stdin | ConvertFrom-Json
    $session = $data.session_id
    if (-not $session) { exit 0 }

    # Some built-in slash commands are handled entirely inside Claude Code and
    # never reach the model — they still fire UserPromptSubmit but they don't
    # represent a real "user replied" signal for super-aware. Filter narrowly:
    # only commands that (a) don't trigger Claude work and (b) should leave any
    # pending notification row intact. /loop, /swarm, and user-defined commands
    # DO reach Claude and must pass through untouched.
    $skipCommands = @('/rename')
    $prompt = [string]$data.prompt
    if ($prompt) {
        $trimmed = $prompt.TrimStart()
        foreach ($cmd in $skipCommands) {
            if ($trimmed -eq $cmd -or $trimmed.StartsWith("$cmd ")) { exit 0 }
        }
    }

    $dir = "$env:USERPROFILE\.claude\sounds\timestamps"
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [DateTimeOffset]::Now.ToUnixTimeSeconds() | Set-Content -Path "$dir\$session" -NoNewline

    $logPath = "$env:USERPROFILE\.claude\notifications.log"
    $record = [ordered]@{
        type       = "resume"
        ts         = [DateTimeOffset]::Now.ToString("o")
        session_id = $session
    } | ConvertTo-Json -Compress
    Add-Content -LiteralPath $logPath -Value $record -Encoding utf8
} catch { exit 0 }
