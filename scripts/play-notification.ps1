$thresholdSeconds = 15
$elapsed = 99999
$projectName = $null
$conversationName = $null
$sessionId = $null
$cwd = $null
$transcriptPath = $null
$model = $null
$effort = $null
$logPath = "$env:USERPROFILE\.claude\notifications.log"

try {
    $stdin = [Console]::In.ReadToEnd()
    if ($stdin) {
        $data = $stdin | ConvertFrom-Json
        $sessionId = $data.session_id
        $cwd = $data.cwd
        $transcriptPath = $data.transcript_path
        if ($cwd) { $projectName = Split-Path -Leaf $cwd }
        if ($sessionId) {
            $tsFile = "$env:USERPROFILE\.claude\sounds\timestamps\$sessionId"
            if (Test-Path $tsFile) {
                $start = [int64](Get-Content $tsFile)
                $now = [DateTimeOffset]::Now.ToUnixTimeSeconds()
                $elapsed = $now - $start
            }
        }
    }
} catch {}

if ($sessionId) {
    try {
        $sessionFiles = Get-ChildItem -Path "$env:USERPROFILE\.claude\sessions\*.json" -ErrorAction SilentlyContinue
        foreach ($f in $sessionFiles) {
            $info = Get-Content -Raw $f.FullName | ConvertFrom-Json -ErrorAction SilentlyContinue
            if ($info.sessionId -eq $sessionId -and $info.name) {
                $conversationName = $info.name
                break
            }
        }
    } catch {}
}

# Model — last assistant turn in the transcript. Scan from the end so we don't
# parse every line on long transcripts. Defensive: any failure leaves $model null.
if ($transcriptPath -and (Test-Path $transcriptPath)) {
    try {
        $lines = Get-Content -LiteralPath $transcriptPath -ErrorAction Stop
        for ($i = $lines.Length - 1; $i -ge 0; $i--) {
            $line = $lines[$i]
            if ($line -notmatch '"type":"assistant"') { continue }
            try {
                $entry = $line | ConvertFrom-Json -ErrorAction Stop
                if ($entry.message -and $entry.message.model) {
                    $model = $entry.message.model
                    break
                }
            } catch {}
        }
    } catch {}
}

# Effort level — global Claude Code setting, valid at notification time.
try {
    $settingsPath = "$env:USERPROFILE\.claude\settings.json"
    if (Test-Path $settingsPath) {
        $settings = Get-Content -Raw $settingsPath | ConvertFrom-Json -ErrorAction Stop
        if ($settings.effortLevel) { $effort = [string]$settings.effortLevel }
    }
} catch {}

try {
    $record = [ordered]@{
        type         = "notification"
        ts           = [DateTimeOffset]::Now.ToString("o")
        session_id   = $sessionId
        cwd          = $cwd
        project      = $projectName
        conversation = $conversationName
        elapsed_sec  = $elapsed
        model        = $model
        effort       = $effort
    } | ConvertTo-Json -Compress
    Add-Content -LiteralPath $logPath -Value $record -Encoding utf8
} catch {}

if ($elapsed -lt $thresholdSeconds) { exit 0 }

$announcement = if ($conversationName) { $conversationName } elseif ($projectName) { $projectName } else { $null }
if ($announcement) { $announcement = ($announcement -replace '[-_]', ' ') }

Add-Type -AssemblyName PresentationCore
$player = New-Object System.Windows.Media.MediaPlayer
$player.Open([uri]"$env:USERPROFILE\.claude\sounds\notification.mp3")
$player.Play()
Start-Sleep -Milliseconds 1800
$player.Stop()

if ($announcement) {
    try {
        Add-Type -AssemblyName System.Speech
        $speaker = New-Object System.Speech.Synthesis.SpeechSynthesizer
        $speaker.Rate = 1
        $speaker.Volume = 90
        $speaker.Speak($announcement)
        $speaker.Dispose()
    } catch {}
}
