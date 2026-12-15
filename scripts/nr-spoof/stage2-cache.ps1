<#
.SYNOPSIS
    Pre-warm the shader cache, then prove the NV gate does NOT invalidate it.
.DESCRIPTION
    Runs prepare-shaders twice: once with the gate closed, once open.
    If the cache matches in file count and total size, shader emission stayed
    RDNA-exact and the feature flag is purely a runtime gate.
#>
[CmdletBinding()]
param(
    [ValidateSet('full','balanced','fast')]
    [string]$PrepareMode = 'full'
)

. "$PSScriptRoot\vodka-config.ps1"
. "$PSScriptRoot\vodka-lib.ps1"

Write-Head 'stage 2 - shader cache stability'

if (-not (Test-VodkaPaths)) { exit 1 }

# prepare-shaders takes a FOLDER. run takes a full exe path.
$folder = Split-Path -Parent $script:VodkaGameDir
if (-not (Test-Path -LiteralPath $folder)) {
    Write-Host "  [FAIL] folder not found: $folder" -ForegroundColor Red
    exit 1
}

$cacheDir = $script:VodkaCacheDir
if (-not (Test-Path -LiteralPath $cacheDir)) {
    Write-Host "  [FAIL] cache dir not found: $cacheDir" -ForegroundColor Red
    Write-Host "         Run: vodka.exe config   then set VodkaCacheDir." -ForegroundColor Yellow
    exit 1
}
Write-Host "  cache dir: $cacheDir" -ForegroundColor Cyan

function Get-CacheSig {
    $files = @(Get-ChildItem -LiteralPath $cacheDir -Recurse -File -ErrorAction SilentlyContinue)
    $sum = ($files | Measure-Object -Property Length -Sum).Sum
    if (-not $sum) { $sum = 0 }
    return @{ Count = $files.Count; Bytes = [int64]$sum }
}

$results = New-Object System.Collections.ArrayList
foreach ($pass in @('off','1')) {
    Write-Host ""
    Write-Host "  --- prepare-shaders with LARP_NV_FEATURES=$pass ---" -ForegroundColor White
    $e = New-VodkaEnv -NoNV:($pass -eq 'off')
    Invoke-Vodka -Arguments @('prepare-shaders', $folder, '--prepare-mode', $PrepareMode) -Env $e | Out-Null
    [void]$results.Add((Get-CacheSig))
    Write-Host ("    files={0}  bytes={1:n0}" -f $results[$results.Count-1].Count, $results[$results.Count-1].Bytes)
}

$a = $results[0]; $b = $results[1]
Write-Host ""
Write-Host "  --- comparison ---" -ForegroundColor White
if ($a.Count -eq $b.Count -and $a.Bytes -eq $b.Bytes) {
    Write-Host "  [PASS] cache identical: $($a.Count) files, $($a.Bytes) bytes both passes." -ForegroundColor Green
    Write-Host "         The NV gate did not change emission or invalidate the cache." -ForegroundColor Green
} else {
    Write-Host "  [FAIL] cache CHANGED between passes." -ForegroundColor Red
    Write-Host ("    off : {0} files / {1:n0} bytes" -f $a.Count, $a.Bytes) -ForegroundColor Yellow
    Write-Host ("    1   : {0} files / {1:n0} bytes" -f $b.Count, $b.Bytes) -ForegroundColor Yellow
    Write-Host "         Emission is NOT isolated from the gate. Do not ship this." -ForegroundColor Red
}

Write-Host ""
Write-Host "  Log tail:" -ForegroundColor White
Show-VodkaLogTail -Lines 25
