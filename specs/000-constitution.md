# 000 — Constitution

- Status: `done`
- Depends on: none

## Goal

Lock the architectural rules, Free Pascal conventions, build/packaging layout, mathematical and framebuffer representations, module vocabulary, and CLI contract so implementations do not drift across specifications.

## Language

Code, comments, commit messages, technical files, and everything inside `specs/` are English. Files named `*-PT.md` are Brazilian Portuguese.

## Workspace

The repository uses a root orchestrator `Makefile`, `.make/` bash automation, git-ignored build output under `target/`, and a single Pascal component under `nazca3d/`:

| Directory / File | Role |
| --- | --- |
| `Makefile` | Root orchestrator delegating targets via `$(MAKE) -C nazca3d` |
| `.make/` | Executable bash scripts (`setup.sh`, `build.sh`, `build-linux.sh`, `run.sh`, `test.sh`, `check.sh`, `lint.sh`, `fmt.sh`, `quality.sh`, `clean.sh`) |
| `target/` | Git-ignored build output: `debug/nazca3d`, `release/nazca3d`, `test/nazca3d-tests`, `units/`, `units/release/` |
| `.gitignore` | Bannered ignore rules (`SECRETS`, `PASCAL`, `EDITORS`, `OS`; no AI/agent tooling ignores) |
| `.skeleton.yaml` | Project capability flags (`install: false`, `package: false`, `install_system: false`, `windows: false`) |
| `LICENSE` | MIT License (required from the first commit / `001`) |
| `README.md` | English overview (bootstrap stub from `001`; full structure in `014`) |
| `README-PT.md` | Brazilian Portuguese overview (bootstrap stub paired with `README.md` from `001`; full sync in `014`) |
| `docs/` | Public architecture and module guides (created by `014`, not by `001`) |
| `specs/` | Self-contained architectural specifications governing the project |
| `nazca3d/Makefile` | Component Makefile delegating one-line recipes to `../.make/*.sh` |
| `nazca3d/src/main.pas` | Thin `program nazca3d;` entry point (argv dispatch and runner invocation) |
| `nazca3d/src/framebuffer.pas` | Linear `ARGB8888` RAM framebuffer (`001`) |
| `nazca3d/src/ppm.pas` | Binary P6 PPM exporter (`001`) |
| `nazca3d/src/cli.pas` | CLI argument parser (`003`) |
| `nazca3d/src/module_api.pas` | Module interface, state, and registry (`003`) |
| `nazca3d/src/sdl2_min.pas` | Minimal C ABI bindings to `libSDL2` strictly for window/events/blit (`003`) |
| `nazca3d/src/window.pas` | SDL2 window and streaming `ARGB8888` texture blit wrapper (`003`) |
| `nazca3d/src/runner.pas` | Headless stepper and interactive SDL2 loop (`003`) |
| `nazca3d/src/math3d.pas` | 2D/3D/4D vectors, 4x4 matrices, perspective projection (`004`) |
| `nazca3d/src/raster2d.pas` | Cohen-Sutherland 2D clipper and integer Bresenham line drawer (`004`) |
| `nazca3d/src/mesh.pas` | Mesh records, procedural primitives, OBJ loader, smooth normals (`004`, `009`) |
| `nazca3d/src/clip3d.pas` | Face normals, back-face culling, Sutherland-Hodgman near-plane clipper (`005`) |
| `nazca3d/src/sort_depth.pas` | QuickSort back-to-front triangle depth sorter (`006`) |
| `nazca3d/src/raster_simple.pas` | Basic scanline flat triangle filler (`006`) |
| `nazca3d/src/lighting.pas` | Lambertian diffuse and Phong specular shading (`007`, `009`, `011`) |
| `nazca3d/src/raster_flat.pas` | Top-Left-rule scanline flat triangle rasterizer (`007`) |
| `nazca3d/src/zbuffer.pas` | Per-pixel `1/z` inverse-depth buffer (`008`) |
| `nazca3d/src/raster_z.pas` | Shared screen-vertex type and flat `1/z` Z-buffered rasterizer (`008`) |
| `nazca3d/src/raster_gouraud.pas` | Z-buffered Gouraud RGB-interpolated rasterizer (`009`) |
| `nazca3d/src/texture.pas` | In-memory `ARGB8888` textures, procedural generators, PPM loader, sampler (`010`) |
| `nazca3d/src/raster_tex.pas` | Affine (PS1) and perspective-correct (Quake) textured rasterizers (`010`) |
| `nazca3d/src/raster_phong.pas` | Z-buffered perspective-correct normal interpolation Phong rasterizer (`011`) |
| `nazca3d/src/raycaster.pas` | 2.5D grid map, camera with collision, DDA raycaster, renderer (`012`) |
| `nazca3d/src/fixed16.pas` | FPU-free `16.16` signed fixed-point scalar, trig LUT, vector, matrix math (`013`) |
| `nazca3d/src/raster_fixed.pas` | Pure-integer fixed-point Z-buffer and triangle rasterizers (`013`) |
| `nazca3d/src/mod_01_wireframe.pas` .. `mod_10_fixed_point.pas` | The 10 progressive tutorial modules (`004`..`013`) |
| `nazca3d/tests/test_main.pas` | Standalone test runner program compiling against `nazca3d/src/` (`002`) |
| `nazca3d/tests/test_harness.pas` | Shared assertion helpers and summary reporting (`002`) |
| `nazca3d/tests/test_*.pas` | Per-subsystem unit and integration test units (`002`..`013`) |

## Target environment & Free Pascal standards

- **Toolchain**: Free Pascal Compiler (`fpc >= 3.2.2`), GNU Make, `ptop`, and `bash`. Do not vendor the compiler or call `lazbuild`.
- **Dialect**: Every unit and program starts with `{$MODE OBJFPC}{$H+}`. All compile commands pass `-Mobjfpc -Sc`.
- **External Dependencies**: Pure CPU software rendering using only FPC RTL/FCL units (`SysUtils`, `Math`) plus `libsdl2-dev` (`libSDL2-2.0.so`) via the self-contained `nazca3d/src/sdl2_min.pas` unit.
- **No Hardware Graphics / No 2D Primitives**: OpenGL, Vulkan, DirectX, and SDL2 drawing primitives (`SDL_RenderDrawLine`, `SDL_RenderDrawPoint`, `SDL_RenderFillRect`, etc.) are strictly forbidden. SDL2 is isolated to `sdl2_min.pas` and `window.pas` exclusively for window creation, input/event polling, timing, and blitting the linear `ARGB8888` RAM framebuffer.
- **Build & Quality Contract**:
  - Both `Makefile` and `nazca3d/Makefile` begin with `MAKEFLAGS += --no-print-directory` (line 1), blank line, `.DEFAULT_GOAL := help` (line 3), blank line, and a single alphabetical `.PHONY` line: `build build-linux check clean fmt help lint quality run setup test`.
  - Neither Makefile invokes `fpc` or `ptop` directly; every recipe is one line delegating either to `$(MAKE) -C nazca3d <target>` (root) or `../.make/<script>.sh` (component).
  - Self-documenting `help` uses `grep` + `awk` over `## ` target comments.
  - No target aliases (never add `deb`, `format`, `tests`, or `all`).
  - No Windows cross-compile target (`build-windows` and `.make/build-windows.sh` are intentionally omitted per `.skeleton.yaml` `windows: false`, and no project `AGENTS.md` names Windows).
  - Profiles: `make build` compiles debug (`-g -gl -O-`, units in `target/units/`, output `target/debug/nazca3d`); `make build-linux` compiles release (`-O2 -Xs`, units in `target/units/release/`, output `target/release/nazca3d`).
  - `make check` uses `-Sew` (warnings as errors) and `make lint` uses `-Sehw` (warnings and hints as errors), both outputting under `target/units/`.
  - `make fmt` runs `ptop` on all `*.pas`, `*.pp`, `*.inc`, and `*.lpr` files under `nazca3d/src/` and `nazca3d/tests/`.
  - `make quality` executes `fmt`, then `lint`, then `test`, stopping on the first failure.
  - No packaging or install targets: per `.skeleton.yaml` (`install: false`, `package: false`, `install_system: false`), `package`, `install`, `uninstall`, `install-system`, and `uninstall-system` are intentionally omitted for this project; run binaries directly from `target/debug/nazca3d` or `target/release/nazca3d`.
- **Ignore Rules**: `.gitignore` contains 76-character `====` banners with ALL CAPS titles in exact order: `SECRETS`, `PASCAL` (`target/`, `*.ppu`, `*.o`, `*.or`), `EDITORS`, `OS`. Never ignore `*.pas`, `*.pp`, `*.inc`, `*.lpr`, or AI/agent tooling directories.
- **Entry Point & Isolation**: `main.pas` parses arguments and delegates to `runner.pas`. Domain units never import `sdl2_min.pas` or `window.pas`. `test_main.pas` never compiles `main.pas` (it compiles against units in `nazca3d/src/` via `-Fu`).
- **Exit Codes**: `0` on success (`--help`, `--version`, `--list`, clean interactive exit, successful headless run); `1` on CLI, I/O, or SDL2 initialization errors (message printed to `StdErr`).

## Framebuffer, Math & Data Representation

### Framebuffer (`ARGB8888`)

- Pixel type: `TColor32 = LongWord`.
- Byte packing: `$AARRGGBB` = `(LongWord(A) shl 24) or (LongWord(R) shl 16) or (LongWord(G) shl 8) or LongWord(B)`. Opaque pixels use `A = $FF`.
- Memory layout: row-major linear dynamic array `Pixels: array of TColor32` of length `Width * Height`; pixel `(x, y)` sits at index `y * Width + x`; row pitch is `Width * 4` bytes.
- Screen coordinates: `(0, 0)` is top-left, `+X` points right, `+Y` points down. Pixel centers lie at `(x + 0.5, y + 0.5)`.
- Default resolution: `640 x 480`. Valid CLI bounds: `Width in [64..3840]`, `Height in [64..2160]`.
- SDL2 texture format constant: `SDL_PIXELFORMAT_ARGB8888 = $16362004`.

### 3D Coordinate System, Matrices & Projection

- **Handedness**: Left-handed world and view space. `+X` right, `+Y` up, `+Z` forward into the screen. Default camera sits at `(0, 0, 0)` looking along `+Z`.
- **Default projection**: `fovY = Pi / 3` (`60°`), `zNear = 0.1`, `zFar = 100.0`.
- **Matrices**: Column-vector convention (`v' = M * v`), `TMat4 = array[0..3, 0..3] of Single` indexed as `M[row, col]`.
- **Perspective matrix** `Mat4Perspective(FovYRad, Aspect, ZNear, ZFar)`:
  - `f = 1.0 / Tan(FovYRad * 0.5)`
  - `M[0, 0] = f / Aspect`
  - `M[1, 1] = f`
  - `M[2, 2] = ZFar / (ZFar - ZNear)`
  - `M[2, 3] = -(ZNear * ZFar) / (ZFar - ZNear)`
  - `M[3, 2] = 1.0`
  - All other entries are `0.0`.
  - Maps `z = ZNear` to `ndc.z = 0.0`, `z = ZFar` to `ndc.z = 1.0`, and `clip.w = z`.
- **Perspective divide & viewport transform**:
  - `ndc.x = clip.x / clip.w`, `ndc.y = clip.y / clip.w`, `ndc.z = clip.z / clip.w`, `invZ = 1.0 / clip.w`
  - `sx = (ndc.x + 1.0) * 0.5 * W`
  - `sy = (1.0 - ndc.y) * 0.5 * H`

### Winding & Back-Face Culling

- Front-facing triangles use **clockwise (CW)** vertex order `(v0 -> v1 -> v2)` when viewed from outside in left-handed space.
- Outward face normal: `N = Normalize(Cross(v1 - v0, v2 - v0))`. A front face at `z > 0` facing the origin yields `N.z < 0`.
- View-space back-face test: visible iff `Dot(N, v0) < 0.0`; culled iff `Dot(N, v0) >= 0.0`.
- Screen-space 2D edge function (Y-down): `Edge2D(a, b, c) = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)` is positive (`> 0`) for front-facing triangles.

### Fixed-Point `16.16` Format (`013`)

- Signed 32-bit integer `TFixed16 = LongInt` with 16 integer bits (including sign) and 16 fractional bits (`FIXED_SHIFT = 16`, `FIXED_ONE = 65536`, `FIXED_HALF = 32768`).
- Range: `[-32768.0, +32767.9999847]`, resolution: `1 / 65536 ≈ 0.00001526`.
- Products widen to `Int64` before shifting (`SarInt64(Int64(A) * Int64(B), 16)`).

## Module Vocabulary

| Id | Module Name | Unit | Spec | Technique |
| --- | --- | --- | --- | --- |
| 0 | `00_testcard` | `module_api.pas` (built-in) | `003` | Diagnostic RGB gradient framebuffer test card |
| 1 | `01_wireframe` | `mod_01_wireframe.pas` | `004` | Perspective projection, 4x4 matrices, Bresenham, Cohen-Sutherland 2D clip |
| 2 | `02_backface_culling` | `mod_02_backface_culling.pas` | `005` | Cross/dot back-face culling and Sutherland-Hodgman near-plane 3D clip |
| 3 | `03_painters_algo` | `mod_03_painters_algo.pas` | `006` | Back-to-front QuickSort depth sorting and cyclic-overlap limitation |
| 4 | `04_flat_shading` | `mod_04_flat_shading.pas` | `007` | Top-Left-rule scanline rasterization and Lambertian diffuse lighting |
| 5 | `05_zbuffer` | `mod_05_zbuffer.pas` | `008` | Per-pixel `1/z` depth buffer and hyperbolic interpolation |
| 6 | `06_gouraud_shading` | `mod_06_gouraud_shading.pas` | `009` | Smooth per-vertex normals and bilinear RGB Gouraud interpolation |
| 7 | `07_texture_mapping` | `mod_07_texture_mapping.pas` | `010` | Affine (PS1) vs perspective-correct (Quake) UV texture mapping |
| 8 | `08_phong_shading` | `mod_08_phong_shading.pas` | `011` | Per-pixel normal interpolation and specular Phong lighting |
| 9 | `09_raycasting` | `mod_09_raycasting.pas` | `012` | 2.5D grid DDA raycasting (Wolfenstein 3D style) |
| 10 | `10_fixed_point` | `mod_10_fixed_point.pas` | `013` | FPU-free `16.16` fixed-point math and rasterization |

Default module when `--module` is omitted: `01_wireframe` when registered; otherwise `00_testcard`.

## CLI Flags & Exact Error Messages

| Flag | Short | Argument | Default | Description |
| --- | --- | --- | --- | --- |
| `--help` | `-h` | none | off | Print usage and exit `0` |
| `--version` | `-v` | none | off | Print `nazca3d 0.1.0` and exit `0` |
| `--list` | — | none | off | List registered modules (`id`, `name`, `title`) and exit `0` |
| `--module` | `-m` | `<name\|1..10>` | `01_wireframe` (or `00_testcard`) | Select starting module |
| `--width` | `-w` | `<N>` | `640` | Framebuffer width in `[64..3840]` |
| `--height` | `-H` | `<N>` | `480` | Framebuffer height in `[64..2160]` |
| `--headless` | — | none | off | Run without opening an SDL2 window |
| `--frames` | — | `<N>` | `1` (headless) / unlimited (window) | Number of frames to render (`>= 1`) |
| `--dump` | — | `<path.ppm>` | none | Write final rendered frame as binary P6 PPM |

Exact `StdErr` error strings (exit code `1`):

- `Error: unknown option: <arg>`
- `Error: missing value for <flag>`
- `Error: invalid integer for <flag>: <val>`
- `Error: invalid resolution: <W>x<H> (expected 64..3840 x 64..2160)`
- `Error: unknown module: <name>`
- `Error: invalid frame count: <val> (expected >= 1)`
- `Error: failed to write PPM file: <path>`
- `Error: SDL2 initialization failed: <msg>`

Interactive controls (SDL2 window mode):

- `1`..`9`, `0`: switch directly to modules `01_wireframe`..`10_fixed_point`
- `[` / `]`: cycle to previous / next registered tutorial module
- `Space`: pause / resume animation
- `T`: toggle the active module's comparison / visualization mode
- `W` / `A` / `S` / `D` and `Left` / `Right`: move and rotate camera in `09_raycasting`
- `F12`: dump current frame to `nazca3d_<module>.ppm`
- `ESC`, `Q`, or window close: exit with status `0`

## Specs are the definition

Behavior is whatever the spec text says. A spec does not point to an external repository or unstated source tree. All unit boundaries, record/type definitions, signatures, formulas, limits, binary formats, and exact error messages live directly inside `specs/`.

## Tests & validation

- **Unit & integration suite**: `make test` compiles `nazca3d/tests/test_main.pas` (with `-Fu nazca3d/src`) into `target/test/nazca3d-tests` and runs it without requiring an X11/Wayland display.
- **Static & format gates**: `make fmt` (`ptop`), `make check` (`-Sew`), `make lint` (`-Sehw`).
- **Full quality gate**: `make quality` runs `fmt` → `lint` → `test`, stopping on the first failure.
- **Visual checkpoints**: Every rendering module (`004`..`013`) supports `--headless --module <name> --frames <N> --dump <out.ppm>` so both humans and automated checks can inspect rendered output deterministically.

## Work order

Specs follow numerical order: `000` through `014`.
- Specs start as `specified` (after `000`, which is `done`).
- Exactly one spec is `implementing` at a time.
- Tasks are checked off one by one, keeping `make quality` green (once `002` is in place), before marking the spec `done`.
- All code and test specs (`001`..`013`) complete before the documentation spec (`014`). Root `README.md` / `README-PT.md` stubs and `LICENSE` land in `001`; full bilingual README depth and `docs/` land only in `014`.

## Out of scope

This constitution does not implement executable code, Makefiles, or automation scripts.

## Tasks

None. This constitution is inherited by all subsequent specifications.
