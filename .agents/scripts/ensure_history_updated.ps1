$ErrorActionPreference = 'Stop'

try {
    $rawInput = [Console]::In.ReadToEnd()
    if ([string]::IsNullOrWhiteSpace($rawInput)) {
        Write-Output '{}'
        exit 0
    }

    $payload = $rawInput | ConvertFrom-Json

    # Only check on normal model completion when not already continuing from this hook.
    if ($payload.terminationReason -ne 'NO_TOOL_CALL' -or $payload.continuationActive -eq $true) {
        Write-Output '{}'
        exit 0
    }

    $transcriptPath = $payload.transcriptPath
    if ([string]::IsNullOrWhiteSpace($transcriptPath) -or -not (Test-Path -LiteralPath $transcriptPath)) {
        Write-Output '{}'
        exit 0
    }

    $lines = Get-Content -LiteralPath $transcriptPath -Encoding UTF8
    $lastUserIdx = -1
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        if ($lines[$i] -match '"type"\s*:\s*"USER_INPUT"') {
            $lastUserIdx = $i
            break
        }
    }

    if ($lastUserIdx -lt 0) {
        Write-Output '{}'
        exit 0
    }

    $updatedInTurn = $false
    for ($j = $lastUserIdx + 1; $j -lt $lines.Count; $j++) {
        $line = $lines[$j]
        if ($line -match 'PROJECT_CONTEXT_HISTORY\.md' -and ($line -match '"write_file"' -or $line -match '"edit_file"')) {
            $updatedInTurn = $true
            break
        }
    }

    if ($updatedInTurn) {
        Write-Output '{}'
        exit 0
    }

    $response = @{
        decision = 'continue'
        reason   = 'Before ending this chat, please update PROJECT_CONTEXT_HISTORY.md with what was discussed or changed, files modified, and exact verification status.'
    } | ConvertTo-Json -Compress
    Write-Output $response
}
catch {
    # Fail open so a hook parsing glitch never locks up the chat loop.
    Write-Output '{}'
}
exit 0
