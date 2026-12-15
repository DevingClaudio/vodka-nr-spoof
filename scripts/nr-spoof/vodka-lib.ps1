# ============================================================================
# vodka-lib.ps1 -- shared helpers. Dot-source after vodka-config.ps1.
# ============================================================================

function Write-Head {
    param([string]$Text)
    Write-Host ''
    Write-Host ('=' * 72) -ForegroundColor DarkCyan
    Write-Host "  $Text" -ForegroundColor Cyan
    Write-Host ('=' * 72) -ForegroundColor DarkCyan
}

function Test-VodkaPaths {
    <#  Confirms the configured paths exist. Returns $false on first failure. #>
    $ok = $true

    if (-not (Test-Path -LiteralPath $script:VodkaExe)) {
        Write-Host "  [MISSING] vodka.exe : $($script:VodkaExe)" -ForegroundColor Red
        $ok = $false
    } else {
        Write-Host "  [ok] vodka.exe" -ForegroundColor Green
    }

    if (Test-Path -LiteralPath $script:VodkaGameDir) {
        Write-Host "  [ok] game exe" -ForegroundColor Green
    } else {
        Write-Host "  [MISSING] game exe : $($script:VodkaGameDir)" -ForegroundColor Red
        $ok = $false
    }

    foreach ($p in @(
        @{N='DLSS';       P=$script:VodkaDLSS},
        @{N='Streamline'; P=$script:VodkaStreamline},
        @{N='FSR';        P=$script:VodkaFSR}
    )) {
        if (Test-Path -LiteralPath $p.P) {
            Write-Host ("  [ok] {0} runtime" -f $p.N) -ForegroundColor Green
        } else {
            Write-Host ("  [WARN] {0} runtime absent: {1}" -f $p.N, $p.P) -ForegroundColor Yellow
        }
    }

    if (-not (Test-Path -LiteralPath $script:VodkaLogDir)) {
        New-Item -ItemType Directory -Path $script:VodkaLogDir -Force | Out-Null
        Write-Host "  [ok] created log dir" -ForegroundColor Green
    }
    return $ok
}

function Set-VodkaEnv {
    <#  Sets vars for THIS process only and records the original values so
        Restore-VodkaEnv can put them back. Nothing touches the registry. #>
    param([hashtable]$Vars)

    if (-not $script:VodkaEnvBackup) { $script:VodkaEnvBackup = @{} }

    foreach ($k in $Vars.Keys) {
        if (-not $script:VodkaEnvBackup.ContainsKey($k)) {
            $script:VodkaEnvBackup[$k] = [Environment]::GetEnvironmentVariable($k, 'Process')
        }
        [Environment]::SetEnvironmentVariable($k, $Vars[$k], 'Process')
    }
}

function Restore-VodkaEnv {
    if (-not $script:VodkaEnvBackup) { return }
    foreach ($k in $script:VodkaEnvBackup.Keys) {
        $v = $script:VodkaEnvBackup[$k]
        if ($null -eq $v) {
            [Environment]::SetEnvironmentVariable($k, $null, 'Process')
        } else {
            [Environment]::SetEnvironmentVariable($k, $v, 'Process')
        }
    }
    $script:VodkaEnvBackup = $null
}

function New-VodkaEnv {
    <#  Builds the full env hashtable: runtime paths + logging + caller overrides. #>
    param([hashtable]$Settings = @{}, [switch]$NoNV)

    $e = @{
        LARP_DLSS_PATH       = $script:VodkaDLSS
        LARP_STREAMLINE_DIR  = $script:VodkaStreamline
        LARP_FSR_PATH        = $script:VodkaFSR
        # absolute path is required or logging.rs ignores it
        LARP_LOG_FILE        = (Join-Path $script:VodkaLogDir 'vodka-last.log')
        LARP_LOG             = 'info'
    }
    if (Test-Path -LiteralPath $script:VodkaXeSS) { $e['LARP_XESS_PATH'] = $script:VodkaXeSS }

    # LARP_NV_FEATURES is NOT part of upstream 0.7.3. It only exists in the
    # patched fork (larp-gpu/src/host.rs). Any value other than "off" turns
    # the feature gate on; "off" is the only way to leave it disabled.
    $e['LARP_NV_FEATURES'] = if ($NoNV) { 'off' } else { '1' }

    foreach ($k in $Settings.Keys) {
        if ($null -ne $Settings[$k] -and "$($Settings[$k])" -ne '') { $e[$k] = "$($Settings[$k])" }
    }
    return $e
}

function Invoke-Vodka {
    <#  Runs vodka.exe with the given env, waits, restores env, returns exit code. #>
    param(
        [Parameter(Mandatory)][string[]]$Arguments,
        [hashtable]$Env = @{}
    )

    foreach ($k in $Env.Keys) { [Environment]::SetEnvironmentVariable($k, $Env[$k], 'Process') }

    $before = Get-Date
    try {
        & $script:VodkaExe @Arguments
        $code = $LASTEXITCODE
    } finally {
        Restore-VodkaEnv
    }

    $after = (Get-Date) - $before
    Write-Host ("  exit={0}  elapsed={1:n1}s" -f $code, $after.TotalSeconds) -ForegroundColor DarkGray
    return $code
}

function Show-VodkaLogTail {
    <#  Prints the last N log lines, highlighting the lines that matter. #>
    param([int]$Lines = 40, [string]$Path = (Join-Path $script:VodkaLogDir 'vodka-last.log'))

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Host "  [WARN] no log at $Path" -ForegroundColor Yellow
        Write-Host "         LARP_LOG_FILE must be an ABSOLUTE path." -ForegroundColor Yellow
        return
    }
    Get-Content -LiteralPath $Path -Tail $Lines | ForEach-Object {
        if ($_ -match 'nv_features|feature_nvidia|VendorId|vendor|rdna|host device') {
            Write-Host "  $_" -ForegroundColor Cyan
        } elseif ($_ -match 'error|warn|fail|panic') {
            Write-Host "  $_" -ForegroundColor Yellow
        } else {
            Write-Host "  $_" -ForegroundColor DarkGray
        }
    }
}
