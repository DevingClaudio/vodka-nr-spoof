<#
.SYNOPSIS
    Launch vodka with the NR-spoof environment fully set.
.DESCRIPTION
    Env vars are set for this process only and restored on exit.
    Nothing is written to the registry or to settings.ini.
.EXAMPLE
    .\run.ps1
.EXAMPLE
    .\run.ps1 -Upscaler dlss -Mode quality -FGGen dlss -FG 2x -RR on
.EXAMPLE
    .\run.ps1 -NoNV -Dry
#>
[CmdletBinding()]
param(
    [ValidateSet('off','dlss','fsr','xess')]
    [string]$Upscaler = $script:DefUpscaler,

    [ValidateSet('native','ultra quality','quality','balanced','performance','ultra performance')]
    [string]$Mode = $script:DefMode,

    [ValidateSet('dlss','fsr','xess')]
    [string]$FGGen = $script:DefFGGen,

    [ValidateSet('off','2x','3x','4x')]
    [string]$FG = $script:DefFG,

    [ValidateSet('off','on')]
    [string]$RR = $script:DefRR,

    [ValidateSet('off','on','boost')]
    [string]$Reflex = $script:DefReflex,

    [string]$Resolution = $script:DefRes,

    [ValidateSet('20','30','40','60')]
    [string]$FrameRate = $script:DefFrameRate,

    [switch]$NoNV,
    [switch]$Dry,
    [int]$Tail = 40
)

. "$PSScriptRoot\vodka-config.ps1"
. "$PSScriptRoot\vodka-lib.ps1"

Write-Head 'vodka launch'

if (-not (Test-VodkaPaths)) {
    Write-Host "`n  Fix vodka-config.ps1 first." -ForegroundColor Red
    exit 1
}

if ($Resolution -notin $script:ValidResolutions) {
    Write-Host "`n  '$Resolution' is not a resolution vodka accepts." -ForegroundColor Red
    Write-Host "  Valid: $($script:ValidResolutions -join ', ')" -ForegroundColor Yellow
    exit 1
}

$settings = @{
    LARP_UPSCALER         = $Upscaler
    LARP_UPSCALER_SCALE   = $Mode
    LARP_FRAME_GENERATOR  = $FGGen
    LARP_FRAME_GENERATION = $FG
    LARP_RR               = $RR
    LARP_REFLEX           = $Reflex
    LARP_RESOLUTION       = $Resolution
    LARP_FRAME_RATE       = $FrameRate
}

$vEnv = New-VodkaEnv -Settings $settings -NoNV:$NoNV

Write-Host "`n  Environment that will be set:" -ForegroundColor White
foreach ($k in ($vEnv.Keys | Sort-Object)) {
    Write-Host ("    {0,-22} = {1}" -f $k, $vEnv[$k])
}

if ($NoNV) {
    Write-Host "`n  LARP_NV_FEATURES=off -> gate closed, RDNA baseline." -ForegroundColor Yellow
} else {
    Write-Host "`n  LARP_NV_FEATURES=1 -> feature gate OPEN on this Radeon host." -ForegroundColor Green
    Write-Host "  Shader emission + cache stay RDNA-exact (separate HOST_NVIDIA flag)." -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "  NOTE: these three have NO env var (settings.rs: env: None)." -ForegroundColor Yellow
Write-Host "  A script cannot set them. Use settings.ini or the F10 menu:" -ForegroundColor Yellow
Write-Host "    - neural_rendering        (DLSS 5 Neural Rendering)" -ForegroundColor Yellow
Write-Host "    - neural_rendering_scale" -ForegroundColor Yellow
Write-Host "    - frame_warp              (Reflex 2 Frame Warp)" -ForegroundColor Yellow

if ($Dry) {
    Write-Host "`n  -Dry: not launching." -ForegroundColor Cyan
    exit 0
}

Write-Host "`n  Launching..." -ForegroundColor White
$code = Invoke-Vodka -Arguments @(
    'run', $script:VodkaGameDir, '--execute', '--console', 'series-s'
) -Env $vEnv

Write-Host "`n  --- last $Tail log lines ---" -ForegroundColor White
Show-VodkaLogTail -Lines $Tail

exit $code
