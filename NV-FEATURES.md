# NV-FEATURES (LARP_NV_FEATURES)

Feature gate that lets the DLSS family — **DLSS upscaling, Ray Reconstruction,
Frame Generation and Reflex** — run on an **AMD host adapter** whose vendor
queries are covered by a scoped Streamline GPU spoof. Written for the RX 9070 XT
running VODKA alongside the NeuralHub / `DLSS-NR-on-AMD` mod (the spoof itself is
done by NeuralHub's Streamline DLLs, not by VODKA), see
[skuza/vodka issue #1514](https://github.com/skuza-oss/vodka/issues/1514).

## Why a second gate?

VODKA already had one NVIDIA switch — `HOST_NVIDIA` — but the shader emitter
reads it: flipping it would change shader emission and poison the translation
cache with NV-targeted output on a Radeon host. So this patch splits the two:

- **`HOST_NVIDIA`** (unchanged) — the *real* adapter. The shader emitter keeps
  reading it, so emission and the translation cache stay RDNA-exact.
- **`FEATURE_NVIDIA`** (new) — what the DLSS/RR/FG/Reflex *gates* consult.
  Set at host init from `LARP_NV_FEATURES`; the four gates accept either switch
  (`dlss::prepare`, `reflex::load`, etc.), and Streamline is initialized when
  either flag is on.

## Usage

```text
LARP_NV_FEATURES=1            # any value other than "off" enables the feature gate
```

- Set it in the environment VODKA inherits. Default: off; `off` (case-insensitive)
  disables it explicitly. Unmanaged `LARP_*` variables pass through from the GUI
  launcher, so setting `LARP_NV_FEATURES=1` as a user or system environment
  variable reaches `vodka.exe`; a terminal launch (`LARP_NV_FEATURES=1 vodka.exe`,
  or exporting it first) works the same.
- Requirements as with the mod itself: Windows 11 + DX12, a Streamline GPU spoof
  active on the host (NeuralHub `GpuSpoof=Streamline`), Adrenalin 26.1.1+.
- Shaders still compile for RDNA — only the *feature gates* think NVIDIA.

## Files touched (patch vs upstream)

| File | Change |
|---|---|
| `crates/larp-shader/src/emit/lower.rs` | new `FEATURE_NVIDIA` atomic + `set_feature_nvidia()` / `feature_nvidia()` |
| `crates/larp-shader/src/emit/mod.rs` | re-export |
| `crates/larp-gpu/src/host.rs` | set the gate at host init (`LARP_NV_FEATURES`), init Streamline when gated on |
| `crates/larp-gpu/src/dlss.rs` | `prepare()` accepts the feature gate |
| `crates/larp-gpu/src/reflex.rs` | `load()` accepts the feature gate |

## Build

```text
cargo build -p larp            # produces target/debug/vodka.exe (or release)
LARP_NV_FEATURES=1 vodka.exe   # run with the gate on
```

No original game files, SDK binaries or Streamline DLLs are shipped here — same
as upstream: supply your own copy of the title and your own mod/DLL set.
