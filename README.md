# nazca3d

Pure CPU software 3D rendering engine written from scratch in Free Pascal with 10 progressive tutorial modules over a linear `ARGB8888` RAM framebuffer.

## Highlights

- Pure CPU software rendering directly into a linear `ARGB8888` RAM framebuffer with zero hardware graphics APIs
- Ten progressive tutorial modules covering wireframe lines through FPU-free `16.16` fixed-point rasterization
- Strict SDL2 isolation limited to window creation and streaming framebuffer blit in `sdl2_min.pas` and `window.pas`
- Headless execution mode with binary P6 PPM image export for automated tests and reproducible snapshots
- Top-Left-rule scanline rasterization with hyperbolic `1/z` Z-buffer, perspective-correct texturing, and Phong specular shading
- Wolfenstein 3D-style 2.5D DDA grid raycasting with fisheye-free perpendicular distance and toggleable 2D minimap
- FPU-free `16.16` signed fixed-point math, lookup-table trigonometry, and integer scanline rasterizer
- Strict Free Pascal quality harness covering `ptop` formatting, `-Sehw` lint checks, and unit/integration test suites

## Overview

`nazca3d` reconstructs classic historical 3D computer graphics techniques step by step in Free Pascal without OpenGL, Vulkan, DirectX, or SDL2 drawing primitives. Every pixel is computed on the CPU inside a linear `ARGB8888` memory buffer and either blitted to an SDL2 window or exported directly as a binary P6 PPM image. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/MODULES.md](docs/MODULES.md) for pipeline details and per-module walkthroughs.

## Prerequisites

- **Free Pascal Compiler (`fpc >= 3.2.2`)** — compiles the engine and test harness
- **`ptop`** — Free Pascal source formatter used by `make fmt` (included with FPC utilities)
- **`libsdl2-dev`** — runtime/link library used solely for creating the window and blitting the RAM framebuffer
- **GNU `make`** — orchestrates build, check, lint, format, test, and run targets

## Installation

### Build from Source

`nazca3d` builds locally from source with no system-wide setup or packaging targets:

```bash
git clone https://github.com/carlosrabelo/nazca3d.git
cd nazca3d
make build-linux
```

The optimized release binary is written to `./target/release/nazca3d`. For development with debug symbols and bounds information, run `make build`, which produces `./target/debug/nazca3d`.

## Quick Start

```bash
make build
./target/debug/nazca3d --list
./target/debug/nazca3d --headless --module 08_phong_shading --frames 25 --dump target/08_phong_shading.ppm
```

## Usage

### CLI Flags

| Flag | Description |
| --- | --- |
| `-h`, `--help` | Show help message and exit |
| `-v`, `--version` | Show version (`nazca3d 0.1.0`) and exit |
| `--list` | List registered modules and exit |
| `-m`, `--module <name\|id>` | Select module by name or numeric ID (also accepted as a single positional argument) |
| `-w`, `--width <N>` | Framebuffer width (`64..3840`, default `640`) |
| `-H`, `--height <N>` | Framebuffer height (`64..2160`, default `480`) |
| `--headless` | Render without opening an SDL2 window |
| `--frames <N>` | Number of frames to render (`>= 1`) |
| `--dump <path.ppm>` | Write final rendered frame as binary P6 PPM |

### Tutorial Modules

| ID | Name | Technique |
| --- | --- | --- |
| `0` | `00_testcard` | Diagnostic `ARGB8888` gradient framebuffer |
| `1` | `01_wireframe` | Perspective projection, 4x4 matrices, Bresenham lines, Cohen-Sutherland 2D clipping |
| `2` | `02_backface_culling` | Cross/dot face normals, back-face culling, Sutherland-Hodgman near-plane clipping |
| `3` | `03_painters_algo` | Back-to-front QuickSort depth ordering and cyclic-overlap limitation demo |
| `4` | `04_flat_shading` | Top-Left-rule scanline rasterizer and Lambertian directional diffuse lighting |
| `5` | `05_zbuffer` | Per-pixel inverse-depth (`1/z`) buffer and hyperbolic interpolation |
| `6` | `06_gouraud_shading` | Smooth per-vertex normals, UV sphere/torus meshes, bilinear RGB interpolation |
| `7` | `07_texture_mapping` | Procedural/PPM textures, affine (PS1-style) vs perspective-correct (Quake-style) UVs |
| `8` | `08_phong_shading` | Perspective-correct normal interpolation and per-pixel Phong specular reflection |
| `9` | `09_raycasting` | 2.5D grid raycasting (DDA), fisheye-free distance, textured walls, 2D minimap |
| `10` | `10_fixed_point` | FPU-free `16.16` fixed-point math, trig LUT, and integer Z-buffered rasterizer |

### Interactive Keyboard Controls

| Key | Action |
| --- | --- |
| `T` | Toggle module comparison mode (wireframe overlay, depth view, affine/persp, minimap, etc.) |
| `P` | Toggle perspective-correct vs affine texturing in `10_fixed_point` |
| `Space` | Pause / resume animation |
| `W`/`A`/`S`/`D`, Arrow keys | Move/strafe/turn camera in `09_raycasting` |
| `F12` | Dump current frame to `nazca3d_<module>.ppm` |
| `ESC` / `Q` | Quit |

### Examples

```bash
# Open interactive window starting at Phong shading (positional ID, flag, or make run)
./target/debug/nazca3d 8
./target/debug/nazca3d --module 08_phong_shading
make run 8

# Render 20 headless frames of texture mapping at 800x600
./target/debug/nazca3d --headless --module 07_texture_mapping --width 800 --height 600 --frames 20 --dump target/tex.ppm

# Export the FPU-free fixed-point cube
./target/debug/nazca3d --headless --module 10_fixed_point --frames 25 --dump target/fixed.ppm
```

## Project Layout

```text
nazca3d/
├── src/          # Engine units and 10 progressive tutorial modules (mod_01..mod_10)
└── tests/        # Free Pascal unit and integration test suites (test_main.pas)
docs/             # Bilingual architecture and module tutorial guides
specs/            # Design specifications and task checklists (000..014)
target/           # Build outputs (target/debug/, target/release/, target/test/, git-ignored)
.make/            # Shell scripts backing Makefile targets
.skeleton.yaml    # Project scaffold feature flags
Makefile          # Root orchestrator Makefile
```

## Development

```bash
make setup        # Verify fpc, ptop, and SDL2 development dependencies
make build        # Debug build into target/debug/nazca3d
make build-linux  # Release build into target/release/nazca3d
make run          # Run debug build (e.g. make run 5 or make run ARGS="...")
make test         # Compile and run the Free Pascal test suite
make check        # Strict compile check (-Sew)
make lint         # Strict lint check (-Sehw)
make fmt          # Format Pascal sources with ptop
make quality      # Format, lint, and run all tests
make clean        # Remove target/ build artifacts
```

## License

This project is licensed under the MIT License — see [LICENSE](LICENSE) for details.
