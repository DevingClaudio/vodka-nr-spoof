<#
.SYNOPSIS
    Verify the vodka.exe build, the host GPU, and the runtime folders.
#>
[CmdletBinding()]
param()

. "$PSScriptRoot\vodka-config.ps1"
. "$PSScriptRoot\vodka-lib.ps1"

Write-Head 'pre-flight check'

# ---- 1. is this the PATCHED build? -----------------------------------------
# LARP_NV_FEATURES exists only in the patched fork, never in upstream 0.7.3.
# The var name is a literal in the binary, so finding it proves the patch.
if (-not (Test-Path -LiteralPath $script:VodkaExe)) {
    Write-Host "  [FAIL] vodka.exe not found: $($script:VodkaExe)" -ForegroundColor Red
    exit 1
}

$fs = [System.IO.File]::OpenRead($script:VodkaExe)
try {
    $cap = [Math]::Min($fs.Length, 200MB)
    $buf = New-Object byte[] $cap
    [void]$fs.Read($buf, 0, $cap)
    $text = [System.Text.Encoding]::ASCII.GetString($buf)
} finally { $fs.Dispose() }

$patched = $text.Contains('LARP_NV_FEATURES')
if ($patched) {
    Write-Host "  [ok]   patched build: LARP_NV_FEATURES present in binary" -ForegroundColor Green
} else {
    Write-Host "  [FAIL] UNPATCHED: LARP_NV_FEATURES not in binary" -ForegroundColor Red
    Write-Host "         This is plain upstream 0.7.3. The gate will not exist." -ForegroundColor Yellow
}

foreach ($s in @('LARP_DLSS_PATH','LARP_LOG_FILE')) {
    if ($text.Contains($s)) { Write-Host "  [ok]   contains $s" -ForegroundColor Green }
    else { Write-Host "  [warn] lacks $s" -ForegroundColor Yellow }
}

# ---- 2. host GPU -----------------------------------------------------------
Write-Host ""
Write-Host "  Host adapters:" -ForegroundColor White
Get-CimInstance Win32_VideoController | ForEach-Object {
    Write-Host ("    {0}" -f $_.Name)
    Write-Host ("      driver : {0}" -f $_.DriverVersion)
    if ($_.AdapterRAM) {
        # legacy 32-bit field, overflows past 4 GB
        Write-Host ("      AdapterRAM : {0:n1} GB (32-bit field, caps at 4 GB)" -f ($_.AdapterRAM / 1GB)) -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "  Expected here: vendor 0x1002 (AMD), RDNA4 (gfx1201)." -ForegroundColor DarkGray
Write-Host "  The console DXGI shim always claims AMD -- trust vodka's own log," -ForegroundColor DarkGray
Write-Host "  not in-game vendor queries." -ForegroundColor DarkGray

# ---- 3. runtimes ------------------------------------------------------------
Write-Host ""
Write-Host "  Runtimes:" -ForegroundColor White
foreach ($p in @(
    @{N='DLSS';       P=$script:VodkaDLSS},
    @{N='Streamline'; P=$script:VodkaStreamline},
    @{N='FSR';        P=$script:VodkaFSR}
)) {
    if (Test-Path -LiteralPath $p.P) {
        $n = @(Get-ChildItem -LiteralPath $p.P -File -ErrorAction SilentlyContinue).Count
        Write-Host ("    [ok]   {0,-10} {1} file(s)" -f $p.N, $n) -ForegroundColor Green
    } else {
        Write-Host ("    [warn] {0,-10} missing: {1}" -f $p.N, $p.P) -ForegroundColor Yellow
    }
}

# ---- 4. active paths --------------------------------------------------------
Write-Host ""
Write-Host "  vodka.exe config:" -ForegroundColor White
& $script:VodkaExe config 2>&1 | Select-Object -First 20 | ForEach-Object {
    Write-Host "    $_" -ForegroundColor DarkGray
}

Write-Host ""
if ($patched) {
    Write-Host "  Pre-flight complete. Next: .\stage1-gate.ps1" -ForegroundColor Green
} else {
    Write-Host "  Pre-flight FAILED. Build the patched binary first." -ForegroundColor Red
}
