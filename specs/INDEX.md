# Spec index

`nazca3d` (pure CPU software 3D rendering engine written from scratch in Free Pascal, organized as 10 progressive tutorial modules over a linear `ARGB8888` RAM framebuffer with a minimal SDL2 window/blit layer) is defined by the specs in this directory. There is no checklist beside them.

Specs start as `draft` or `specified`. Refine the text until it is stable. No source or test is added while a spec is `draft`.

When implementation opens, follow numeric order. One spec is `implementing` at a time. Inside it, implement the first unchecked task and stop. The next task starts only when work on it is opened. Prefer one git commit per task.

Task boxes live in the spec file, not here.

| Status | Meaning |
| --- | --- |
| `draft` | Text is in the tree and still being refined. Do not implement. |
| `specified` | Text is accepted. Still do not implement until it moves to `implementing`. |
| `implementing` | The one open spec. Its first unchecked task is the only work in progress. |
| `done` | Every task in that file is checked and its tests pass. |

## Order

`000` → `001` → `002` → `003` → `004` → `005` → `006` → `007` → `008` → `009` → `010` → `011` → `012` → `013` → `014`.

Gates:

- `001` establishes the canonical Pascal repository bootstrap (`.gitignore`, `LICENSE`, bilingual `README*` stubs) and the minimal runnable `nazca3d` binary with linear `ARGB8888` framebuffer and P6 PPM dump before any harness or feature spec.
- `002` provides the Makefiles, `.make/*.sh` automation scripts, and Free Pascal test harness (`make quality`) before feature specs (`003`..`013`).
- `003` provides the CLI option parser, module registry, minimal SDL2 window/blit layer, and headless/interactive runner before the 10 progressive tutorial modules (`004`..`013`).
- Feature specs (`004`..`013`) build the 10 progressive historical rendering modules strictly on earlier units with zero forward dependencies.
- `014` (`- Kind: documentation`) is the last numbered spec; full bilingual `README.md` / `README-PT.md` depth and `docs/` guides wait until all code and tests for `001`..`013` exist. The bootstrap `README*` stubs and `LICENSE` are already present from `001`.

## Specs

| Id | Status | Depends on | Spec |
| --- | --- | --- | --- |
| 000 | `done` | none | [Constitution](000-constitution.md) |
| 001 | `implementing` | 000 | [Foundation](001-foundation.md) |
| 002 | `specified` | 001 | [Test infrastructure](002-test-infrastructure.md) |
| 003 | `specified` | 001, 002 | [Window and runner](003-window-and-runner.md) |
| 004 | `specified` | 002, 003 | [01 Wireframe](004-wireframe.md) |
| 005 | `specified` | 004 | [02 Back-face culling](005-backface-culling.md) |
| 006 | `specified` | 005 | [03 Painter's algorithm](006-painters-algorithm.md) |
| 007 | `specified` | 005, 006 | [04 Flat shading](007-flat-shading.md) |
| 008 | `specified` | 007 | [05 Z-buffer](008-zbuffer.md) |
| 009 | `specified` | 008 | [06 Gouraud shading](009-gouraud-shading.md) |
| 010 | `specified` | 008 | [07 Texture mapping](010-texture-mapping.md) |
| 011 | `specified` | 009 | [08 Phong shading](011-phong-shading.md) |
| 012 | `specified` | 003, 010 | [09 Raycasting](012-raycasting.md) |
| 013 | `specified` | 008, 010 | [10 Fixed point](013-fixed-point.md) |
| 014 | `specified` | 001, 002, 003, 004, 005, 006, 007, 008, 009, 010, 011, 012, 013 | [Documentation](014-documentation.md) |
