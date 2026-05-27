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

function Get-ChangedFiles {
    $changed = New-Object System.Collections.Generic.List[string]

    $diffNames = & git diff --name-only --diff-filter=ACMRTUXB
    foreach ($item in $diffNames) {
        if ($item) {
            $changed.Add($item.Trim())
        }
    }

    $untracked = & git ls-files --others --exclude-standard
    foreach ($item in $untracked) {
        if ($item) {
            $changed.Add($item.Trim())
        }
    }

    $changed | Sort-Object -Unique
}

try {
    $script:RepoRoot = (& git rev-parse --show-toplevel).Trim()
    if (-not $script:RepoRoot) {
        throw 'Unable to resolve repository root.'
    }

    Set-Location $script:RepoRoot
    $script:LogPath = Join-Path $script:RepoRoot '.codex/hooks/hook.log'
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $script:LogPath) | Out-Null

    Write-HookLog '[HOOK] Stop test and commit started'

    $userName = (& git config --get user.name).Trim()
    $userEmail = (& git config --get user.email).Trim()
    if (-not $userName -or -not $userEmail) {
        Write-HookLog 'commit blocked: git user.name or user.email is missing'
        Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = 'git user.name or user.email is missing' })
        exit 0
    }

    $changedFiles = @(Get-ChangedFiles)
    if ($changedFiles.Count -eq 0) {
        Write-HookLog 'no changes detected'
        Write-Output (Write-Json @{ continue = $true })
        exit 0
    }

    $htmlFiles = @($changedFiles | Where-Object { $_ -like '*.html' })
    $pythonFiles = @($changedFiles | Where-Object { $_ -like '*.py' })

    foreach ($file in $htmlFiles) {
        $fullPath = Join-Path $script:RepoRoot $file
        if (-not (Test-Path -LiteralPath $fullPath)) {
            Write-HookLog "validation failed: missing HTML file $file"
            Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = "missing HTML file: $file" })
            exit 1
        }

        $content = Get-Content -LiteralPath $fullPath -Raw
        foreach ($pattern in @('(?is)<html\b', '(?is)<head\b', '(?is)<body\b')) {
            if ($content -notmatch $pattern) {
                Write-HookLog "validation failed: HTML structure check failed for $file"
                Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = "HTML structure check failed: $file" })
                exit 1
            }
        }
    }

    foreach ($file in $pythonFiles) {
        $fullPath = Join-Path $script:RepoRoot $file
        if (-not (Test-Path -LiteralPath $fullPath)) {
            Write-HookLog "validation failed: missing Python file $file"
            Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = "missing Python file: $file" })
            exit 1
        }

        $compileResult = & python -m py_compile $fullPath 2>&1
        if ($LASTEXITCODE -ne 0) {
            Write-HookLog "validation failed: py_compile failed for $file"
            Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = "py_compile failed: $file" })
            exit 1
        }
    }

    Write-HookLog ('validated files: ' + ($changedFiles -join ', '))
    $null = & git add . 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-HookLog 'git add failed'
        Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = 'git add failed' })
        exit 1
    }

    $null = & git commit -m "auto: Codex generated update" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-HookLog 'git commit failed'
        Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = 'git commit failed' })
        exit 1
    }

    $commitHash = (& git rev-parse HEAD).Trim()
    Write-HookLog "commit hash: $commitHash"
    Write-Output (Write-Json @{ continue = $false; status = 'committed'; commit = $commitHash })
    exit 0
}
catch {
    if (-not (Test-Path -LiteralPath $script:LogPath)) {
        $script:LogPath = Join-Path (Get-Location) '.codex/hooks/hook.log'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $script:LogPath) | Out-Null
    }
    Write-HookLog ("Stop error: " + $_.Exception.Message)
    Write-Output (Write-Json @{ continue = $false; status = 'blocked'; reason = $_.Exception.Message })
    exit 1
}
