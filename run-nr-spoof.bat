@echo off
rem =====================================================================
rem  run-nr-spoof.bat -- start VODKA with the NR-Spoof feature gate
rem  (DLSS-NR on AMD / NeuralHub mod) for RX 9070 XT + Streamline spoof.
rem
rem  Place this in the folder containing larp-launcher.exe / vodka.exe,
rem  double-click it, or run it from a terminal.
rem =====================================================================
setlocal

cd /d "%~dp0"

rem ---- REQUIRED: unlock DLSS / Ray Reconstruction / FG / Reflex on AMD --
rem      any value other than "off" enables the feature gate (NV-FEATURES.md).
rem      Unmanaged LARP_* variables pass through from the GUI launcher.
set "LARP_NV_FEATURES=1"

rem ---- Optional extras (uncomment as needed) -----------------------------
rem set "LARP_PIPELINE_BANNER=startup"    rem show shader compile only during startup
rem set "LARP_LAZY_PIPELINES=1"            rem skip replay of the full pipeline list
rem set "LARP_DLSS_KEEP_SR=1"              rem keep SR loaded while Ray Reconstruction is active
rem set "LARP_SHADER_REPLACE=%~dp0shader-replace"   rem override compiled-shader folder

rem ---- Direct-mode only: game dir if vodka.exe is started without the GUI --
rem      (the launcher sets LARP_GAME_DIR etc. itself from launcher-config.json)
rem if not defined LARP_GAME_DIR set "LARP_GAME_DIR=C:\Games\GTA6"

 echo ============================================
 echo  NR-Spoof run
 echo  folder           : %~dp0
 echo  LARP_NV_FEATURES : %LARP_NV_FEATURES%
 echo ============================================

if exist "%~dp0larp-launcher.exe" (
    echo Starting larp-launcher.exe (GUI)...
    start "" "%~dp0larp-launcher.exe"
) else if exist "%~dp0vodka.exe" (
    echo Starting vodka.exe directly...
    start "" "%~dp0vodka.exe"
) else (
    echo.
    echo  ERROR: no larp-launcher.exe or vodka.exe in this folder.
    echo  Copy the binaries here first:
    echo    launcher\src-tauri\target\debug\larp-launcher.exe
    echo    target\debug\vodka.exe
    echo.
    pause
)
