<#
.SYNOPSIS
    The A/B test: does LARP_NV_FEATURES actually open the feature gate?
.DESCRIPTION
    Runs vodka twice with the gate closed and open, then greps both logs for
    the lines that reveal what the layer decided about the host vendor.
    This is the single most useful piece of evidence you can collect.
#>
[CmdletBinding()]
param()

. "$PSScriptRoot\vodka-config.ps1"
. "$PSScriptRoot\vodka-lib.ps1"

Write-Head 'stage 1 - feature gate A/B'

if (-not (Test-VodkaPaths)) { exit 1 }

$log = Join-Path $script:VodkaLogDir 'vodka-last.log'
$patterns = 'nv_features|feature_nvidia|vendor|VendorId|rdna|host device|upscaler|frame gen|reflex|ray recon'

$passes = @(
    @{ Label = 'off'; NoNV = $true  },
    @{ Label = '1';   NoNV = $false }
)

foreach ($pass in $passes) {
    $tag = $pass.Label
    Write-Host ""
    Write-Host "===== LARP_NV_FEATURES = $tag =====" -ForegroundColor Cyan

    if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue }

    $e = New-VodkaEnv -Settings @{ LARP_RR = 'on'; LARP_REFLEX = 'on' } -NoNV:$pass.NoNV
    Invoke-Vodka -Arguments @('run', $script:VodkaGameDir, '--execute', '--console', 'series-s') -Env $e | Out-Null

    $out = Join-Path $script:VodkaLogDir ("gate-{0}.log" -f $tag)
    if (Test-Path -LiteralPath $log) { Copy-Item -LiteralPath $log $out -Force }

    Write-Host ""
    Write-Host "  Matching lines:" -ForegroundColor White
    if (Test-Path -LiteralPath $out) {
        $hits = Select-String -LiteralPath $out -Pattern $patterns -ErrorAction SilentlyContinue | Select-Object -First 25
        if ($hits) { $hits | ForEach-Object { Write-Host "    $($_.Line)" -ForegroundColor DarkGray } }
        else { Write-Host "    (no matches - check LARP_LOG_FILE is an absolute path)" -ForegroundColor Yellow }
    } else {
        Write-Host "    (no log produced)" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "  WHAT TO LOOK FOR" -ForegroundColor Yellow
Write-Host "  ----------------" -ForegroundColor Yellow
Write-Host "  In gate-1.log you want the layer treating the host as NVIDIA for" -ForegroundColor Yellow
Write-Host "  FEATURE purposes (RR / FG / Reflex enabled) while the shader path" -ForegroundColor Yellow
Write-Host "  still reports vendor 0x1002 and rdna true." -ForegroundColor Yellow
Write-Host ""
Write-Host "  If gate-off and gate-1 produce identical lines, the patch is not" -ForegroundColor Yellow
Write-Host "  active in this binary, or LARP_NV_FEATURES is being ignored." -ForegroundColor Yellow
Write-Host ""
Write-Host "  Send me BOTH files. They settle the question." -ForegroundColor Yellow
