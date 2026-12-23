# 014 — Documentation

- Status: `implementing`
- Depends on: `001`, `002`, `003`, `004`, `005`, `006`, `007`, `008`, `009`, `010`, `011`, `012`, `013`
- Kind: documentation

## Goal

Publish the complete bilingual `README.md` / `README-PT.md` and technical architecture and module tutorial guides under `docs/` covering all 10 software-rendering modules, CLI flags, controls, and build/run workflows.

## Invariants

From [000-constitution.md](000-constitution.md):

- English documentation files (`README.md`, `docs/ARCHITECTURE.md`, `docs/MODULES.md`) are the source of truth.
- Paired Brazilian Portuguese files (`README-PT.md`, `docs/ARCHITECTURE-PT.md`, `docs/MODULES-PT.md`) maintain identical heading hierarchy and section order.
- Commands, flags, file paths, unit names, and technical terms remain untranslated inside fenced code blocks.
- `README.md` follows the canonical section order and formatting rules (`## Highlights` uses 6–10 plain bullets with no bold labels and no trailing periods; `## Project Layout` is used, not `## Project Structure`; `## Development` lists Pascal `make` targets; no `build-windows`, no `package`/`deb`, and no `install`/`uninstall`/`install-system`/`uninstall-system` targets).
- No changes to source code, tests, Makefiles, or `.make/` scripts.

## Behavior

### Full `README.md` (Canonical Structure)

Expand `README.md` from the `001` bootstrap stub to exact section order:

1. `# nazca3d` + one-line present-tense description (does not start with "A tool that...").
2. `## Highlights` — 8 plain bullets covering: pure CPU `ARGB8888` rendering, 10 progressive modules, minimal SDL2 window/blit isolation, headless PPM output, perspective-correct Z-buffer/texturing/Phong, Wolfenstein-style DDA raycasting, FPU-free `16.16` fixed-point pipeline, zero-warning strict FPC test/lint/format harness. No bold prefixes, no trailing periods.
3. `## Overview` — 2–4 sentences explaining the progressive tutorial design and zero hardware-acceleration rule.
4. `## Prerequisites` — `fpc >= 3.2.2`, `ptop`, `libsdl2-dev`, and GNU `make`.
5. `## Installation` — Build from source only (`make build-linux` → `./target/release/nazca3d` and `make build` → `./target/debug/nazca3d`); no install, uninstall, or package targets.
6. `## Quick Start` — `make build`, `./target/debug/nazca3d`, and headless `--dump` snippet.
7. `## Usage` — CLI flags table, module list (`01_wireframe` .. `10_fixed_point`), interactive keyboard shortcuts, and self-contained copy-paste command examples.
8. `## Project Layout` — top-level tree showing `.skeleton.yaml`, `nazca3d/src/`, `nazca3d/tests/`, `target/`, `.make/`, `docs/`, `specs/`.
9. `## Development` — canonical Pascal targets (`make setup`, `make build`, `make build-linux`, `make run`, `make test`, `make check`, `make lint`, `make fmt`, `make quality`, `make clean`).
10. `## License` — references `[LICENSE](LICENSE)` (MIT).

### Bilingual Sync `README-PT.md`

- Exact structural mirror of `README.md` using Portuguese headings: `## Destaques`, `## Visão Geral`, `## Pré-requisitos`, `## Instalação`, `## Início Rápido`, `## Uso`, `## Estrutura do Projeto`, `## Desenvolvimento`, `## Licença`.
- `diff <(grep "^[#]" README.md) <(grep "^[#]" README-PT.md)` has matching heading counts and levels (and identical structure when heading labels are mapped).

### Architecture Guides (`docs/ARCHITECTURE.md`, `docs/ARCHITECTURE-PT.md`)

- Full rendering pipeline diagram (ASCII or Mermaid flowchart): Mesh → Model/View → Back-Face Cull → Near-Plane Clip → Projection → Viewport → Rasterizer (`Flat` / `Z-Buffer` / `Gouraud` / `Textured` / `Phong` / `Fixed16`) → `ARGB8888` RAM Framebuffer → SDL2 Blit or P6 PPM.
- Exact `ARGB8888` packing, row-major memory layout, left-handed coordinate conventions, `Mat4Perspective` formula, CW winding rules, and `16.16` fixed-point format.
- SDL2 strict isolation rules and module registry design.

### Module Tutorial Guides (`docs/MODULES.md`, `docs/MODULES-PT.md`)

- One dedicated section per module (`01_wireframe` through `10_fixed_point`) detailing:
  - Historical graphics technique and owning Pascal units.
  - Core mathematical formulas and algorithmic tradeoffs.
  - What `T` toggles interactively.
  - Exact headless command (`./target/debug/nazca3d --headless --module <name> --frames <N> --dump target/<name>.ppm`).

## Acceptance

- Heading parity checks pass:
  - `diff <(grep "^[#]" README.md | sed 's/[^#]//g') <(grep "^[#]" README-PT.md | sed 's/[^#]//g')` is empty.
  - `diff <(grep "^[#]" docs/ARCHITECTURE.md | sed 's/[^#]//g') <(grep "^[#]" docs/ARCHITECTURE-PT.md | sed 's/[^#]//g')` is empty.
  - `diff <(grep "^[#]" docs/MODULES.md | sed 's/[^#]//g') <(grep "^[#]" docs/MODULES-PT.md | sed 's/[^#]//g')` is empty.
- All relative Markdown links in `README.md`, `README-PT.md`, and `docs/*.md` resolve to existing files.
- All 10 module identifiers (`01_wireframe` .. `10_fixed_point`) appear in `README.md`, `README-PT.md`, `docs/MODULES.md`, and `docs/MODULES-PT.md`.
- `README.md` contains no `build-windows`, no `make package`, no `make install`, no `install-system`, no `deb` alias, no `## Project Structure`, and no bold-labeled bullets under `## Highlights`.
- `make quality` remains green (exit `0`).

## Out of scope

- Any code, test, Makefile, or `.make/` changes (already completed in `001`..`013`).
- External website hosting or video/GIF asset generation.

## Tasks

Check a box only in the change that implements that task. One change implements one task and stops. Set this spec to `done` in [INDEX.md](INDEX.md) only when every box is checked. Prefer one git commit per task. Keep each task atomic — do not join independent deliverables with "and".

- [x] 014.1 Expand `README.md` — write the full canonical English README covering Highlights, Overview, Prerequisites, Installation, Quick Start, Usage, Project Layout, Development, and License.
- [x] 014.2 Sync `README-PT.md` — write the exact Brazilian Portuguese mirror of `README.md` and verify heading-level parity.
- [x] 014.3 Write `docs/ARCHITECTURE.md` and `docs/ARCHITECTURE-PT.md` — document the software rendering pipeline, `ARGB8888` layout, math conventions, SDL2 isolation, and verify heading parity.
- [ ] 014.4 Write `docs/MODULES.md` and `docs/MODULES-PT.md` — document all 10 progressive modules with formulas, `T` toggles, and headless PPM commands; verify heading parity and links.
