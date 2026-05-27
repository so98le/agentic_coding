Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-HookLog {
    param([Parameter(Mandatory = $true)][string]$Message)

    $timestamp = Get-Date -Format o
    Add-Content -Path $script:LogPath -Value "$timestamp $Message"
}

function Write-Json {
    param([Parameter(Mandatory = $true)][hashtable]$Payload)

    $Payload | ConvertTo-Json -Compress
}

try {
    $script:RepoRoot = (& git rev-parse --show-toplevel).Trim()
    if (-not $script:RepoRoot) {
        throw 'Unable to resolve repository root.'
    }

    Set-Location $script:RepoRoot
    $script:LogPath = Join-Path $script:RepoRoot '.codex/hooks/hook.log'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $script:LogPath) | Out-Null

    Write-HookLog '[HOOK] PostToolUse html validation started'

    $status = & git status --porcelain -- index.html
    if (-not $status) {
        Write-Output (Write-Json @{ status = 'skip'; reason = 'index.html unchanged' })
        exit 0
    }

    $indexPath = Join-Path $script:RepoRoot 'index.html'
    if (-not (Test-Path -LiteralPath $indexPath)) {
        Write-HookLog 'index.html validation failed: file is missing'
        Write-Output (Write-Json @{ status = 'blocked'; reason = 'index.html is changed but missing' })
        exit 1
    }

    $html = Get-Content -LiteralPath $indexPath -Raw
    $required = @(
        @{ name = '<html'; pattern = '(?is)<html\b' },
        @{ name = '<head'; pattern = '(?is)<head\b' },
        @{ name = '<body'; pattern = '(?is)<body\b' }
    )

    foreach ($item in $required) {
        if ($html -notmatch $item.pattern) {
            Write-HookLog "index.html validation failed: missing $($item.name)"
            Write-Output (Write-Json @{ status = 'blocked'; reason = "index.html is missing $($item.name) element" })
            exit 1
        }
    }

    Write-HookLog 'index.html validation succeeded'
    Write-Output (Write-Json @{ status = 'success'; file = 'index.html' })
    exit 0
}
catch {
    if (-not (Test-Path -LiteralPath $script:LogPath)) {
        $script:LogPath = Join-Path (Get-Location) '.codex/hooks/hook.log'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $script:LogPath) | Out-Null
    }
    Write-HookLog ("PostToolUse error: " + $_.Exception.Message)
    Write-Output (Write-Json @{ status = 'blocked'; reason = $_.Exception.Message })
    exit 1
}
