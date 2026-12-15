# ============================================================================
# vodka-config.ps1 -- EDIT THIS FILE ONLY
# Paths and defaults for the NR-spoof helper scripts.
# Every value here was verified against vodka 0.7.3 source.
# ============================================================================

# Full path to the patched vodka.exe (the one with LARP_NV_FEATURES support).
# Default guess assumes a portable install beside the scripts.
$script:VodkaExe = 'C:\vodka\vodka-0.7.3-nv.exe'

# Folder that CONTAINS the game executable, not the exe itself.
# prepare-shaders takes a folder; run takes a full exe path.
$script:VodkaGameDir = 'F:\Games\Scarlett\game_scarlett_master.exe'

# Runtime folders, same ones scripts/get-runtimes.ps1 populates.
$script:VodkaDLSS       = 'C:\vodka\dlss'
$script:VodkaStreamline = 'C:\vodka\streamline'
$script:VodkaFSR        = 'C:\vodka\fsr'
$script:VodkaXeSS       = 'C:\vodka\xess'

# Log written by LARP_LOG_FILE. MUST be an absolute path or vodka ignores it.
# Verified: crates/larp-core/src/logging.rs reads LARP_LOG_FILE as an absolute path.
$script:VodkaLogDir = 'C:\vodka\logs'

# ---- Defaults for run.ps1 switches -----------------------------------------
# All values below are the EXACT strings settings.rs accepts.
$script:DefUpscaler = 'off'      # off | dlss | fsr | xess
$script:DefMode     = 'native'   # native | ultra quality | quality | balanced | performance | ultra performance
$script:DefFGGen    = 'dlss'     # dlss | fsr | xess
$script:DefFG       = 'off'      # off | 2x | 3x | 4x
$script:DefRR       = 'off'      # off | on
$script:DefReflex   = 'off'      # off | on | boost
$script:DefRes      = '1920x1080'
$script:DefFrameRate= '60'       # 20 | 30 | 40 | 60 only

# Resolutions vodka actually accepts (settings.rs has a fixed table).
# Anything outside this list is rejected -- 2560x1440 IS valid.
$script:ValidResolutions = @(
    '3840x2400','3840x2160','3440x1440','2560x1600','2560x1440',
    '1920x1200','1920x1080','1680x1050','1664x936','1280x800','1280x720'
)

# The three DLSS-5-era settings that have NO environment variable at all.
# settings.rs marks these env: None. They are settings.ini / F10-menu only.
# A script CANNOT enable them. Listed so the scripts warn instead of lying.
$script:MenuOnlySettings = @(
    'neural_rendering',        # DLSS 5 Neural Rendering
    'neural_rendering_scale',  # NR model resolution
    'frame_warp'               # Reflex 2 Frame Warp
)

# Explicit cache dir. vodka defaults to %LOCALAPPDATA%\larp\cache, or a
# "cache" folder beside vodka.exe for a portable install. vodka.exe config
# prints whichever is active -- paste it here.
$script:VodkaCacheDir = 'C:\vodka\cache'
