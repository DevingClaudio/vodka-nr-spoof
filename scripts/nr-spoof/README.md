# NR-Spoof helper scripts

PowerShell helpers for running the vodka NR-spoof build on an AMD host
(9070 XT / RDNA4) with DLSS, Ray Reconstruction and Frame Generation gated on
through `LARP_NV_FEATURES`.

These scripts only ever **launch** vodka. They do not rebuild it.

---

## What is actually true (verified against source)

| Fact | Where |
|---|---|
| `LARP_NV_FEATURES` does **not** exist in upstream 0.7.3 | `grep` over `crates/` returns nothing |
| It exists only in this fork's patch | `crates/larp-gpu/src/host.rs` |
| The gate is fully wired (defined, exported, called) | `lower.rs` -> `mod.rs` -> `host.rs` |
| Emission stays RDNA-exact regardless of the flag | separate `HOST_NVIDIA` flag, untouched |
| Three settings have **no env var at all** | `settings.rs`, `env: None` |

### The three settings a script CANNOT set

```
neural_rendering        (DLSS 5 Neural Rendering)
neural_rendering_scale
frame_warp              (Reflex 2 Frame Warp)
```

All three are marked `env: None` in `settings.rs`. They are reachable only via
`settings.ini` or the F10 in-game menu. Any tooling that claims to set these
from the environment is wrong.

### Corrected names (earlier drafts had these wrong)

| Purpose | Correct env var | Wrong in earlier notes |
|---|---|---|
| Upscaler vendor | `LARP_UPSCALER` | - |
| Upscaler quality | `LARP_UPSCALER_SCALE` | `LARP_UPSCALER_MODE` |
| Frame gen count | `LARP_FRAME_GENERATION` | - |
| Frame gen vendor | `LARP_FRAME_GENERATOR` | - |
| Ray Reconstruction | `LARP_RR` | - |
| Reflex | `LARP_REFLEX` | - |
| Resolution | `LARP_RESOLUTION` | - |

`LARP_FRAMETIMES`, `LARP_PIPELINE_TRACE`, `LARP_PREPARE_ONLY` and
`LARP_PREPARE_SAVE` **do not exist in upstream 0.7.3**. They are
`vodka-rdna` fork additions. Ignore any advice that uses them here.

### Accepted values

```
LARP_UPSCALER         off | dlss | fsr | xess
LARP_UPSCALER_SCALE   native | ultra quality | quality | balanced
                      | performance | ultra performance
LARP_FRAME_GENERATION off | 2x | 3x | 4x
LARP_FRAME_GENERATOR  dlss | fsr | xess
LARP_RR               off | on
LARP_REFLEX           off | on | boost
LARP_FRAME_RATE       20 | 30 | 40 | 60
LARP_DISPLAY_MODE     borderless | windowed
LARP_HDR              off | on
LARP_RESOLUTION       fixed table only (see vodka-config.ps1)
```

`LARP_RESOLUTION` is validated against a **closed list**. `2560x1440` is valid.
An arbitrary resolution is rejected outright.

### Logging

`LARP_LOG_FILE` is real, but it lives in `crates/larp-core/src/logging.rs` and
**must be an absolute path** or vodka silently ignores it. Without it you get
stderr only, and the A/B test shows you nothing.

---

## Setup

Edit **`vodka-config.ps1`**. It is the only file you need to touch:

```powershell
$script:VodkaExe      = 'C:\vodka\vodka-0.7.3-nv.exe'
$script:VodkaGameDir  = 'F:\Games\Scarlett\game_scarlett_master.exe'
$script:VodkaCacheDir = 'C:\vodka\cache'
```

`VodkaGameDir` is the **full path to the game exe**. `prepare-shaders` derives
its folder from that via `Split-Path`, since the two subcommands take different
arguments: `run` wants an exe path, `prepare-shaders` wants a folder.

## Usage

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass

.\check.ps1           # is this the patched build? which GPU? which runtimes?
.\stage1-gate.ps1     # the A/B test -- run this first
.\stage2-cache.ps1    # cache stays RDNA-exact
.\run.ps1             # day-to-day launching
```

```powershell
.\run.ps1 -Upscaler dlss -Mode quality -FGGen dlss -FG 2x -RR on -Resolution 2560x1440
.\run.ps1 -NoNV       # baseline, gate closed
.\run.ps1 -Dry        # print the env, launch nothing
```

## Safety properties

* Env vars are set for **this process only** and restored in a `finally` block.
* Nothing is written to the registry, `settings.ini`, or the shader cache.
* Every `-Upscaler` / `-Mode` / `-FG` / `-RR` value is constrained by
  `[ValidateSet]`, so a typo fails at bind time instead of at runtime.
* `-Dry` prints the environment without launching.

## Underlying CLI

```powershell
vodka.exe run '<game.exe>' --execute --console series-s
vodka.exe prepare-shaders '<folder>' --prepare-mode full|balanced|fast
vodka.exe config
```

`prepare-shaders` defaults to `fast` on the CLI. `--pipelines` means `full`
and cannot be combined with `--prepare-mode`.

## Status

Scripts were **statically checked only** (brace/paren/heredoc balance).
PowerShell could not be executed in the authoring environment, so they have
**not** been run against a real vodka build. Treat the first `check.ps1`
run as the real test.
